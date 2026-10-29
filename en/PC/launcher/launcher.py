#!/usr/bin/python3
"""homeLab launcher. Root control plane; all project/CLI commands run as agent.

Requires Linux, Python >=3.11, POSIX ACL xattrs, dedicated agent UID.
Never invoked setuid. Install root-owned; Windows invokes it via wsl -u root.
"""
import base64
import configparser
import errno
import fcntl
import grp
import json
import os
import pwd
import re
import signal
import stat
import struct
import subprocess
import sys
import time
import uuid
from contextlib import contextmanager
from pathlib import Path

GATE = Path('/builds')
WORK = GATE / 'workspace'
STATE = Path('/var/lib/homelab-launcher')
REGISTRY = Path('/etc/homelab-launcher/registry.json')
ACL = 'system.posix_acl_access'
DEFAULT = 'system.posix_acl_default'
NO_ID = 0xffffffff
SAFE_ENV = {'PATH': '/usr/sbin:/usr/bin:/sbin:/bin', 'LANG': 'C.UTF-8'}


def need(ok, message):
    if not ok:
        raise RuntimeError(message)


def trusted(path, directory=False):
    """No symlinks/writable ancestors in control-plane paths."""
    path = Path(path)
    for item in reversed((path, *path.parents)):
        s = item.lstat()
        need(not stat.S_ISLNK(s.st_mode) and s.st_uid == 0 and not s.st_mode & 0o022,
             f'Untrusted control-plane path: {item}')
    if directory:
        need(path.is_dir(), f'Not a directory: {path}')


def read_registry():
    trusted(REGISTRY)
    cfg = json.loads(REGISTRY.read_text())
    need(isinstance(cfg.get('agents'), dict) and cfg['agents'], 'Configure agents in registry')
    for name, executable in cfg['agents'].items():
        need(name in ('codex', 'claude') and isinstance(executable, str) and executable.startswith('/'),
             'Agent executable must be an absolute path for codex/claude')
    need(cfg.get('defaultAgent') in (None, *cfg['agents']), 'Invalid defaultAgent')
    for name, entry in cfg.get('mcps', {}).items():
        need(re.fullmatch(r'[a-z][a-z0-9_-]*', name), 'Invalid MCP id')
        need(isinstance(entry.get('command'), str) and entry['command'].startswith('/'), 'MCP command must be absolute')
        need(isinstance(entry.get('args', []), list) and all(isinstance(x, str) for x in entry.get('args', [])), 'Invalid MCP args')
    for item in cfg.get('planeWorkspaces', []):
        need(isinstance(item.get('label'), str) and re.fullmatch(r'[a-z0-9][a-z0-9-]*', item.get('slug', '')), 'Invalid Plane workspace')
    return cfg


def users():
    eng, agent = pwd.getpwnam('engineer'), pwd.getpwnam('agent')
    need(agent.pw_uid != eng.pw_uid and min(agent.pw_uid, eng.pw_uid) >= 1000, 'Expected distinct non-root users')
    allowed = {agent.pw_gid}
    try:
        allowed.add(grp.getgrnam('users').gr_gid)
    except KeyError:
        pass
    unexpected = set(os.getgrouplist('agent', agent.pw_gid)) - allowed
    need(not unexpected, f'agent has forbidden supplementary group IDs: {sorted(unexpected)}; only users is allowed')
    return eng, agent


def xget(fd, name):
    try:
        return os.getxattr(fd, name)
    except OSError as e:
        if e.errno == errno.ENODATA:
            return None
        raise


def xput(fd, name, value):
    if value is not None:
        os.setxattr(fd, name, value)
    else:
        try:
            os.removexattr(fd, name)
        except OSError as e:
            if e.errno != errno.ENODATA:
                raise


def entries(fd, default=False):
    raw = xget(fd, DEFAULT if default else ACL)
    if raw:
        need(struct.unpack('<I', raw[:4])[0] == 2, 'Unsupported ACL format')
        return {(tag, uid): perm for tag, perm, uid in struct.iter_unpack('<HHI', raw[4:])}
    mode = stat.S_IMODE(os.fstat(fd).st_mode)
    return {(1, NO_ID): mode >> 6 & 7, (4, NO_ID): mode >> 3 & 7, (32, NO_ID): mode & 7}


def set_entries(fd, acl, default=False):
    blob = struct.pack('<I', 2) + b''.join(struct.pack('<HHI', tag, perm, uid)
                                        for (tag, uid), perm in sorted(acl.items()))
    os.setxattr(fd, DEFAULT if default else ACL, blob)


def access(fd, uid, perm, default=False):
    acl = entries(fd, default)
    acl[(2, uid)] = perm
    # Preserve existing group class effective permissions; expand only for grant.
    mask = acl.get((16, NO_ID), acl[(4, NO_ID)])
    acl[(16, NO_ID)] = mask | perm
    set_entries(fd, acl, default)


@contextmanager
def open_dir(path):
    fd = os.open(path, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        yield fd
    finally:
        os.close(fd)


def tree(fd, rel='', device=None):
    """Yield pinned FDs, never follow symlinks, mountpoints, hardlinked files or devices.

    /builds and workspace are opened independently from trusted parents. The
    human must not move directories during a session. Root never reopens a
    user-controlled path to apply ownership/ACL changes.
    """
    s = os.fstat(fd)
    device = s.st_dev if device is None else device
    need(s.st_dev == device, f'Cross-device mount: {rel}')
    need(stat.S_ISDIR(s.st_mode) or stat.S_ISREG(s.st_mode), f'Special file: {rel}')
    need(not stat.S_ISREG(s.st_mode) or s.st_nlink == 1, f'Hardlink requires manual review: {rel}')
    need(not s.st_mode & 0o6000, f'setuid/setgid object not supported: {rel}')
    yield rel, fd, s
    if stat.S_ISDIR(s.st_mode):
        for name in sorted(os.listdir(fd)):
            # O_NONBLOCK prevents a malicious FIFO replacement from hanging root.
            child = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fd)
            try:
                yield from tree(child, f'{rel}/{name}' if rel else name, device)
            finally:
                os.close(child)


def snap(fd, s):
    return {'dev': s.st_dev, 'ino': s.st_ino, 'uid': s.st_uid, 'gid': s.st_gid,
            'mode': stat.S_IMODE(s.st_mode),
            'acl': {name: base64.b64encode(v).decode() if (v := xget(fd, name)) is not None else None
                    for name in (ACL, DEFAULT)}}


def restore(fd, saved):
    os.fchown(fd, saved['uid'], saved['gid'])
    os.fchmod(fd, saved['mode'])
    for name, value in saved['acl'].items():
        xput(fd, name, base64.b64decode(value) if value is not None else None)


def journal_path():
    return STATE / 'active.json'


def save(data):
    tmp = STATE / 'active.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        os.chmod(tmp, 0o600)
        json.dump(data, f, ensure_ascii=True)
        f.flush()
        os.fsync(f.fileno())
    os.replace(tmp, journal_path())
    with open_dir(STATE) as fd:
        os.fsync(fd)


@contextmanager
def locked():
    trusted(STATE, True)
    with open(STATE / 'session.lock', 'a') as f:
        try:
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise RuntimeError('Another launcher/session is active') from None
        yield


def processes(uid):
    found = []
    for p in Path('/proc').iterdir():
        if p.name.isdigit():
            try:
                status = (p / 'status').read_text()
                ids = re.search(r'^Uid:\s+(.+)$', status, re.M).group(1).split()
                if str(uid) in ids and not re.search(r'^State:\s+Z', status, re.M):
                    found.append(int(p.name))
            except (FileNotFoundError, ProcessLookupError):
                pass
    return found


def kill_agent(uid):
    for sig in (signal.SIGTERM, signal.SIGKILL):
        for _ in range(20):
            pids = processes(uid)
            if not pids:
                return
            for pid in pids:
                try:
                    # pidfd avoids delivering the signal to a reused PID.
                    pfd = os.pidfd_open(pid)
                    try:
                        if pid in processes(uid):
                            signal.pidfd_send_signal(pfd, sig)
                    finally:
                        os.close(pfd)
                except ProcessLookupError:
                    pass
            time.sleep(.1)
    need(not processes(uid), 'agent processes remain; recovery required')


def gate(uid, allow):
    trusted(GATE, True)
    with open_dir(GATE) as fd:
        access(fd, uid, 1 if allow else 0)


def selected(rel, names, whole):
    return whole or (bool(rel) and rel.split('/')[0] in names)


def prepare(names, whole, eng, agent):
    need(not journal_path().exists(), 'Run -Recover for the previous session first')
    need(not processes(agent.pw_uid), 'agent has active processes; close them first')
    gate(agent.pw_uid, False)
    # Reject nested mounts including same-device bind mounts before traversal.
    for line in Path('/proc/self/mountinfo').read_text().splitlines():
        point = line.split()[4].replace('\\040', ' ')
        need(not point.startswith(str(WORK) + '/'), f'Nested mount not supported: {point}')
    snapshots = {}
    with open_dir(WORK) as root:
        for rel, fd, s in tree(root):
            need(s.st_uid in (eng.pw_uid, 0), f'Unexpected owner at {rel}; review before starting')
            # External Git dir / object databases could bypass selected trees.
            if rel.endswith('/.git') or rel == '.git':
                need(stat.S_ISDIR(s.st_mode), 'Linked worktrees/submodules are not supported')
            need(not rel.endswith('/objects/info/alternates'), 'Git alternates are not supported')
            snapshots[rel] = snap(fd, s)
        for name in names:
            need(name in snapshots and stat.S_ISDIR(os.stat(name, dir_fd=root, follow_symlinks=False).st_mode), 'Project changed since menu')
        data = {'id': uuid.uuid4().hex, 'uid': agent.pw_uid, 'engUid': eng.pw_uid, 'engGid': eng.pw_gid,
                'names': names, 'whole': whole, 'files': snapshots}
        save(data)  # Durable BEFORE any workspace ACL mutation.
        for rel, fd, s in tree(root):
            old = snapshots.get(rel)
            need(old and (old['dev'], old['ino']) == (s.st_dev, s.st_ino), 'Workspace changed during preparation')
            if selected(rel, names, whole):
                perm = 7 if stat.S_ISDIR(s.st_mode) or s.st_mode & 0o111 else 6
                access(fd, agent.pw_uid, perm)
                if stat.S_ISDIR(s.st_mode):
                    access(fd, eng.pw_uid, 7, True)
                    access(fd, agent.pw_uid, 7, True)
            else:
                # Deny EVERY unselected object, including public/group-readable files.
                # Root of workspace must remain traversable for named selections.
                access(fd, agent.pw_uid, 1 if not rel else 0)
    return data


def cleanup(data):
    gate(data['uid'], False)
    kill_agent(data['uid'])
    errors = []
    with open_dir(WORK) as root:
        # Symlinks created by the agent are not followed. Keep them for review;
        # a later session refuses them until the human reviews/removes them.
        def visit(fd, rel=''):
            s = os.fstat(fd)
            old = data['files'].get(rel)
            need(s.st_dev == os.fstat(root).st_dev, 'Cleanup refused a mounted tree')
            need(stat.S_ISDIR(s.st_mode) or stat.S_ISREG(s.st_mode), f'Special object in cleanup: {rel}')
            need(not stat.S_ISREG(s.st_mode) or s.st_nlink == 1, f'Cleanup refused hardlink: {rel}')
            if stat.S_ISDIR(s.st_mode):
                for name in os.listdir(fd):
                    childrel = f'{rel}/{name}' if rel else name
                    info = os.stat(name, dir_fd=fd, follow_symlinks=False)
                    if stat.S_ISLNK(info.st_mode):
                        os.chown(name, data['engUid'], data['engGid'], dir_fd=fd, follow_symlinks=False)
                        continue
                    child = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fd)
                    try:
                        visit(child, childrel)
                    finally:
                        os.close(child)
            if old and (old['dev'], old['ino']) == (s.st_dev, s.st_ino):
                restore(fd, old)
            else:
                # New/replaced/renamed objects remain, under engineer's ownership.
                os.fchown(fd, data['engUid'], data['engGid'])
                xput(fd, ACL, None)
                if stat.S_ISDIR(s.st_mode):
                    xput(fd, DEFAULT, None)
                os.fchmod(fd, 0o700 if stat.S_ISDIR(s.st_mode) or s.st_mode & 0o111 else 0o600)
        try:
            visit(root)
        except Exception as e:
            errors.append(str(e))
    need(not errors, 'Cleanup incomplete; /builds remains closed. Fix and run -Recover: ' + '; '.join(errors))
    journal_path().unlink()


def drop(user):
    os.setgroups([])
    os.setgid(user.pw_gid)
    os.setuid(user.pw_uid)
    os.umask(0o077)


def agent_env(cfg, agent):
    return {'HOME': agent.pw_dir, 'USER': 'agent', 'LOGNAME': 'agent',
            'PATH': cfg.get('path', '/usr/local/bin:/usr/bin:/bin'), 'LANG': 'C.UTF-8',
            'TERM': os.environ.get('TERM', 'xterm-256color')}


def preflight(cfg, eng, agent):
    need(cfg.get('isolationReviewed') is True,
         'Set isolationReviewed=true only after migration checks (no agent sudo/Windows/Docker access)')
    wsl = configparser.ConfigParser()
    wsl.read('/etc/wsl.conf')
    for section, key in (('interop', 'enabled'), ('interop', 'appendWindowsPath'), ('automount', 'enabled')):
        need(wsl.getboolean(section, key, fallback=True) is False, f'Required wsl.conf: {section}.{key}=false')
    # Reject currently active Windows interop even if config has not been applied.
    interop = Path('/proc/sys/fs/binfmt_misc/WSLInterop')
    need(not interop.exists() or not interop.read_text().startswith('enabled'), 'Windows interop is still active')
    # Check effective access under agent UID; no secret contents are read.
    checks = [eng.pw_dir, '/run/docker.sock', '/var/run/docker.sock']
    docker = Path('/mnt/wsl/docker-desktop')
    if docker.exists():
        for parent, dirs, files in os.walk(docker, followlinks=False):
            for name in files:
                path = Path(parent) / name
                if path.suffix == '.sock':
                    checks.append(str(path))
    code = 'import os,sys; sys.exit(any(os.access(p,os.R_OK if i==0 else os.W_OK) for i,p in enumerate(sys.argv[1:])))'
    result = subprocess.run(['/usr/bin/python3', '-I', '-c', code, *checks], preexec_fn=lambda: drop(agent), env=SAFE_ENV)
    need(result.returncode == 0, 'agent can access engineer home or Docker socket; migration isolation check failed')


def show_status(names, whole, eng):
    roots = [WORK] if whole and (WORK / '.git').is_dir() else (
        [p for p in WORK.iterdir() if p.is_dir()] if whole else [WORK / n for n in names])
    for root in roots:
        if (root / '.git').is_dir():
            print(f'\nExisting Git changes: {root}', flush=True)
            result = subprocess.run(['/usr/bin/git', '--no-optional-locks', '-c', 'core.fsmonitor=false',
                                     '-c', 'core.hooksPath=/dev/null', '-C', str(root), 'status', '--short'],
                                    preexec_fn=lambda: drop(eng), env={'HOME': eng.pw_dir, **SAFE_ENV})
            need(result.returncode == 0, f'Cannot inspect repository: {root}')


def validate_request(req, cfg):
    need(isinstance(req, dict) and set(req) == {'projects', 'all', 'agent', 'mcp', 'plane'}, 'Invalid request fields')
    names = req['projects']
    need(isinstance(names, list) and all(isinstance(n, str) and n not in ('', '.', '..') and '/' not in n
         and '\\' not in n and not any(ord(c) < 32 for c in n) for n in names), 'Invalid project name')
    need(len(set(names)) == len(names) and type(req['all']) is bool, 'Invalid project selection')
    need(bool(names) != req['all'], 'Choose projects OR all workspace')
    need(req['agent'] in cfg['agents'], 'Unknown agent')
    need(isinstance(req['mcp'], list) and all(isinstance(m, str) and m in cfg.get('mcps', {}) for m in req['mcp']), 'Unknown MCP')
    need(len(set(req['mcp'])) == len(req['mcp']), 'Duplicate MCP')
    slugs = [w['slug'] for w in cfg.get('planeWorkspaces', [])]
    need((req['plane'] in slugs) if 'plane' in req['mcp'] else req['plane'] is None, 'Invalid Plane selection')


def toml(value):
    if isinstance(value, dict):
        return '{' + ', '.join(json.dumps(k) + ' = ' + toml(v) for k, v in value.items()) + '}'
    if isinstance(value, list):
        return '[' + ', '.join(toml(x) for x in value) + ']'
    return json.dumps(value, ensure_ascii=False)


def cli_command(req, cfg, existing_mcp=()):
    paths = [str(WORK)] if req['all'] else [str(WORK / n) for n in req['projects']]
    # Keep cwd at first selection: CLI sandbox needn't grant the whole workspace.
    command = [cfg['agents'][req['agent']]]
    servers = {}
    for name in req['mcp']:
        item = cfg['mcps'][name]
        servers[name] = {'command': item['command'], 'args': item.get('args', [])}
        if name == 'plane':
            servers[name]['env'] = {'PLANE_WORKSPACE_SLUG': req['plane']}
    if req['agent'] == 'codex':
        command += ['--sandbox', 'workspace-write', '--ask-for-approval', 'on-request',
                    '-c', 'features.apps=false']
        # Codex merges tables: mcp_servers={} does NOT clear configured servers.
        for name in sorted(set(existing_mcp) | set(servers)):
            # CLI key parser splits dot paths; quoted keys are not unquoted in
            # Codex 0.164.0. Reject names we cannot address unambiguously.
            need(re.fullmatch(r'[A-Za-z0-9_-]+', name), 'Unsupported Codex MCP id; use letters/digits/_/-')
            prefix = 'mcp_servers.' + name
            command += ['-c', prefix + '.enabled=' + ('true' if name in servers else 'false')]
            if name in servers:
                for key, value in servers[name].items():
                    command += ['-c', prefix + '.' + key + '=' + toml(value)]
    else:
        command += ['--strict-mcp-config', '--mcp-config', json.dumps({'mcpServers': servers})]
    for path in paths[1:]:
        command += ['--add-dir', path]
    return command, paths


def run_cli(req, cfg, agent):
    """Runs only AFTER dropping UID. No agent config/code is parsed/executed as root."""
    command, paths = cli_command(req, cfg)
    env = agent_env(cfg, agent)
    env['GIT_CONFIG_COUNT'] = str(len(paths))
    for i, path in enumerate(paths):
        env[f'GIT_CONFIG_KEY_{i}'] = 'safe.directory'
        env[f'GIT_CONFIG_VALUE_{i}'] = path
    os.chdir(paths[0])
    if req['agent'] == 'codex':
        def discover(overrides):
            probe = subprocess.run([command[0], *overrides, 'mcp', 'list', '--json'],
                                   env=env, capture_output=True, text=True, timeout=30)
            need(probe.returncode == 0, 'Cannot verify Codex MCP selection; run codex mcp list under agent to diagnose')
            return json.loads(probe.stdout)
        existing = discover(['-c', 'features.apps=false'])
        command, _ = cli_command(req, cfg, [x['name'] for x in existing])
        overrides = []
        for i, arg in enumerate(command):
            if arg == '-c':
                overrides += ['-c', command[i + 1]]
        actual = discover(overrides)
        active = {x['name'] for x in actual if x.get('enabled', True)}
        need(active == set(req['mcp']), 'Codex merged unexpected MCP servers; refusing session')
        for item in actual:
            if item['name'] in active:
                desired = cfg['mcps'][item['name']]
                transport = item.get('transport', {})
                need(transport.get('type') == 'stdio' and transport.get('command') == desired['command']
                     and (transport.get('args') or []) == desired.get('args', []),
                     'Codex MCP transport differs from trusted registry')
    os.execve(command[0], command, env)


def catalog(cfg):
    with open_dir(WORK) as fd:
        names = []
        for name in sorted(os.listdir(fd)):
            s = os.stat(name, dir_fd=fd, follow_symlinks=False)
            if stat.S_ISDIR(s.st_mode) and not any(ord(c) < 32 for c in name):
                names.append({'id': name, 'label': name})
    return {'projects': names, 'defaultAgent': cfg.get('defaultAgent'),
            'agents': [{'id': name, 'label': name} for name in cfg['agents']],
            'mcps': [{'id': name, 'label': obj.get('label', name)} for name, obj in cfg.get('mcps', {}).items()],
            'planeWorkspaces': cfg.get('planeWorkspaces', []), 'recoveryRequired': journal_path().exists()}


def guard(session_id):
    # Independent process: survives a killed Windows terminal/root supervisor.
    while journal_path().exists():
        try:
            with locked():
                if journal_path().exists():
                    data = json.loads(journal_path().read_text())
                    if data['id'] == session_id:
                        cleanup(data)
                return
        except RuntimeError as e:
            if str(e) != 'Another launcher/session is active':
                raise
        time.sleep(1)


def main():
    need(os.geteuid() == 0, 'Invoke from Windows with wsl -u root; never grant agent sudo')
    trusted(Path(__file__).resolve())
    trusted(GATE, True)
    trusted(STATE, True)
    action = sys.argv[1] if len(sys.argv) > 1 else ''
    if action == 'guard':
        guard(sys.argv[2]); return
    with locked():
        if action == 'recover':
            if journal_path().exists():
                cleanup(json.loads(journal_path().read_text()))
            print('Recovery complete; WSL and IDE were not stopped.'); return
        cfg = read_registry()
        if action == 'catalog':
            print(json.dumps(catalog(cfg))); return
        need(action == 'run' and len(sys.argv) == 3 and len(sys.argv[2]) < 65536, 'Use catalog, run <base64-json>, recover')
        req = json.loads(base64.b64decode(sys.argv[2], validate=True))
        validate_request(req, cfg)
        eng, agent = users()
        preflight(cfg, eng, agent)
        need(not journal_path().exists(), 'Run -Recover first')
        for sig in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
            signal.signal(sig, lambda *_: (_ for _ in ()).throw(KeyboardInterrupt()))
        try:
            data = prepare(req['projects'], req['all'], eng, agent)
            subprocess.Popen(['/usr/bin/python3', '-I', str(Path(__file__).resolve()), 'guard', data['id']],
                             stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                             stderr=open(STATE / 'guard.log', 'a'), start_new_session=True, close_fds=True, env=SAFE_ENV)
            show_status(req['projects'], req['all'], eng)
            gate(agent.pw_uid, True)
            pid = os.fork()
            if pid == 0:
                try:
                    # Do not let the unprivileged child keep the supervisor's
                    # flock/journal descriptors alive after supervisor death.
                    os.closerange(3, 65536)
                    drop(agent)
                    run_cli(req, cfg, agent)
                except BaseException as e:
                    print(f'Agent startup failed: {e}', file=sys.stderr, flush=True)
                    os._exit(1)
            _, status = os.waitpid(pid, 0)
            need(os.waitstatus_to_exitcode(status) == 0, 'Agent exited with an error')
        finally:
            # A second Ctrl+C must not interrupt cleanup; guard covers SIGKILL.
            for sig in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
                signal.signal(sig, signal.SIG_IGN)
            if journal_path().exists():
                cleanup(json.loads(journal_path().read_text()))


if __name__ == '__main__':
    try:
        main()
    except (Exception, KeyboardInterrupt) as error:
        print(f'homeLab: {error or "Session interrupted"}', file=sys.stderr)
        sys.exit(1)
