"""Linux integration tests. Root required; only temporary directories/numeric UIDs.
No real WSL users, Docker configuration, projects or credentials are modified.
"""
import importlib.util
import json
import os
import pwd
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import time
from types import SimpleNamespace
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('launcher', Path(__file__).with_name('launcher.py'))
L = importlib.util.module_from_spec(spec)
spec.loader.exec_module(L)


class UserGroupTests(unittest.TestCase):
    def test_group_allowlist(self):
        engineer = SimpleNamespace(pw_uid=1000, pw_gid=1000)
        agent = SimpleNamespace(pw_uid=1002, pw_gid=1002)
        with patch.object(L.pwd, 'getpwnam', side_effect=lambda name: agent if name == 'agent' else engineer), \
             patch.object(L.grp, 'getgrnam', return_value=SimpleNamespace(gr_gid=123)):
            for groups in ([1002], [1002, 123], [123, 1002]):
                with self.subTest(groups=groups), patch.object(L.os, 'getgrouplist', return_value=groups):
                    self.assertEqual(L.users(), (engineer, agent))
            for groups in ([1002, 27], [1002, 123, 999]):
                with self.subTest(groups=groups), patch.object(L.os, 'getgrouplist', return_value=groups):
                    with self.assertRaisesRegex(RuntimeError, 'forbidden supplementary'):
                        L.users()
            with patch.object(L.grp, 'getgrnam', side_effect=KeyError('users')), \
                 patch.object(L.os, 'getgrouplist', return_value=[1002]):
                self.assertEqual(L.users(), (engineer, agent))


class LauncherTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='homelab-test-')
        self.base = Path(self.tmp.name)
        os.chmod(self.base, 0o755)
        L.GATE = self.base / 'builds'
        L.WORK = L.GATE / 'workspace'
        L.STATE = self.base / 'state'
        L.GATE.mkdir(mode=0o700)
        L.WORK.mkdir(mode=0o700)
        L.STATE.mkdir(mode=0o700)
        self.eng = SimpleNamespace(pw_uid=60101, pw_gid=60101)
        self.agent = SimpleNamespace(pw_uid=60102, pw_gid=60102)
        self.original_trusted = L.trusted
        L.trusted = lambda *args: None  # Test paths intentionally live under /tmp.
        for name in ('alpha', 'beta', 'space and $quote'):
            p = L.WORK / name
            p.mkdir(mode=0o755)
            (p / 'file').write_text(name)
        (L.WORK / 'root-secret').write_text('not selected')
        for p in (L.WORK, *L.WORK.rglob('*')):
            os.chown(p, self.eng.pw_uid, self.eng.pw_gid)
        self.cfg = {'agents': {'codex': '/bin/false', 'claude': '/bin/false'},
                    'mcps': {'plane': {'command': '/bin/false'}},
                    'planeWorkspaces': [{'label': 'Personal', 'slug': 'personal'}]}

    def tearDown(self):
        L.trusted = self.original_trusted
        self.tmp.cleanup()

    def as_agent(self, code, *args):
        return subprocess.run([sys.executable, '-I', '-c', code, *map(str, args)],
                              preexec_fn=lambda: L.drop(self.agent), capture_output=True, text=True)

    def readable(self, path):
        return self.as_agent('import sys; open(sys.argv[1]).read()', path).returncode == 0

    def test_selective_access_edit_and_cleanup_new_file(self):
        original = (L.WORK / 'alpha/file').stat().st_mode
        data = L.prepare(['alpha'], False, self.eng, self.agent)
        L.gate(self.agent.pw_uid, True)
        self.assertTrue(self.readable(L.WORK / 'alpha/file'))
        self.assertFalse(self.readable(L.WORK / 'beta/file'))
        self.assertFalse(self.readable(L.WORK / 'root-secret'))
        result = self.as_agent('import pathlib,sys; p=pathlib.Path(sys.argv[1]); (p/"file").write_text("changed"); (p/"new").write_text("result")', L.WORK / 'alpha')
        self.assertEqual(result.returncode, 0, result.stderr)
        L.cleanup(data)
        self.assertFalse(self.readable(L.WORK / 'alpha/file'))
        self.assertEqual((L.WORK / 'alpha/file').read_text(), 'changed')
        self.assertEqual((L.WORK / 'alpha/file').stat().st_mode, original)
        self.assertEqual((L.WORK / 'alpha/new').stat().st_uid, self.eng.pw_uid)
        # A future session must not reopen previous agent-owned results.
        data = L.prepare(['beta'], False, self.eng, self.agent)
        L.gate(self.agent.pw_uid, True)
        self.assertFalse(self.readable(L.WORK / 'alpha/new'))
        self.assertTrue(self.readable(L.WORK / 'beta/file'))
        L.cleanup(data)

    def test_all_including_new_project(self):
        data = L.prepare([], True, self.eng, self.agent)
        L.gate(self.agent.pw_uid, True)
        self.assertTrue(self.readable(L.WORK / 'root-secret'))
        result = self.as_agent('import pathlib,sys; p=pathlib.Path(sys.argv[1])/"fresh"; p.mkdir(); (p/"result").write_text("ok")', L.WORK)
        self.assertEqual(result.returncode, 0, result.stderr)
        L.cleanup(data)
        self.assertEqual((L.WORK / 'fresh/result').read_text(), 'ok')
        self.assertEqual((L.WORK / 'fresh/result').stat().st_uid, self.eng.pw_uid)

    def test_multiple_and_spaces(self):
        data = L.prepare(['alpha', 'space and $quote'], False, self.eng, self.agent)
        L.gate(self.agent.pw_uid, True)
        self.assertTrue(self.readable(L.WORK / 'space and $quote/file'))
        self.assertFalse(self.readable(L.WORK / 'beta/file'))
        L.cleanup(data)

    def test_symlink_escape_rejected_before_grant(self):
        (L.WORK / 'alpha/escape').symlink_to('/etc')
        with self.assertRaises(OSError):
            L.prepare(['alpha'], False, self.eng, self.agent)
        self.assertFalse(self.readable(L.WORK / 'alpha/file'))
        self.assertFalse(L.journal_path().exists())

    def test_hardlink_rejected(self):
        os.link(L.WORK / 'alpha/file', self.base / 'outside')
        with self.assertRaisesRegex(RuntimeError, 'Hardlink'):
            L.prepare(['alpha'], False, self.eng, self.agent)

    def test_cleanup_ignores_created_symlink_target(self):
        outside = self.base / 'private'
        outside.write_text('untouched')
        before = outside.stat()
        data = L.prepare(['alpha'], False, self.eng, self.agent)
        L.gate(self.agent.pw_uid, True)
        result = self.as_agent('import os,sys; os.symlink(sys.argv[1],sys.argv[2])', outside, L.WORK / 'alpha/link')
        self.assertEqual(result.returncode, 0, result.stderr)
        L.cleanup(data)
        self.assertEqual(outside.stat().st_uid, before.st_uid)
        self.assertEqual(outside.stat().st_mode, before.st_mode)
        self.assertEqual(outside.read_text(), 'untouched')

    def test_partial_grant_recovery_and_lock(self):
        data = L.prepare(['alpha'], False, self.eng, self.agent)
        self.assertTrue(L.journal_path().exists())
        with self.assertRaisesRegex(RuntimeError, 'Recover'):
            L.prepare(['beta'], False, self.eng, self.agent)
        L.cleanup(json.loads(L.journal_path().read_text()))
        self.assertFalse(L.journal_path().exists())
        with L.locked():
            with self.assertRaisesRegex(RuntimeError, 'active'):
                with L.locked():
                    pass

    def test_failure_keeps_gate_closed_and_journal(self):
        data = L.prepare(['alpha'], False, self.eng, self.agent)
        L.gate(self.agent.pw_uid, True)
        os.link(L.WORK / 'alpha/file', self.base / 'late-link')
        with self.assertRaisesRegex(RuntimeError, 'Cleanup incomplete'):
            L.cleanup(data)
        self.assertFalse(self.readable(L.WORK / 'alpha/file'))
        self.assertTrue(L.journal_path().exists())
        (self.base / 'late-link').unlink()
        L.cleanup(data)

    def test_guard_recovers_sigkill_of_supervisor(self):
        bootstrap = '''
import importlib.util,pathlib,sys,time
s=importlib.util.spec_from_file_location('L',sys.argv[1]); L=importlib.util.module_from_spec(s); s.loader.exec_module(L)
from types import SimpleNamespace
L.GATE=pathlib.Path(sys.argv[2]); L.WORK=L.GATE/'workspace'; L.STATE=pathlib.Path(sys.argv[3]); L.trusted=lambda *a:None
'''
        supervisor = bootstrap + '''
with L.locked():
 d=L.prepare(['alpha'],False,SimpleNamespace(pw_uid=60101,pw_gid=60101),SimpleNamespace(pw_uid=60102,pw_gid=60102))
 L.gate(60102,True)
 print(d['id'],flush=True)
 time.sleep(30)
'''
        args = [str(Path(L.__file__)), str(L.GATE), str(L.STATE)]
        proc = subprocess.Popen([sys.executable, '-I', '-c', supervisor, *args], stdout=subprocess.PIPE, text=True)
        guard = None
        try:
            session_id = proc.stdout.readline().strip()
            self.assertTrue(session_id)
            guard = subprocess.Popen([sys.executable, '-I', '-c', bootstrap + '\nL.guard(sys.argv[4])', *args, session_id])
            self.assertTrue(self.readable(L.WORK / 'alpha/file'))
            proc.kill(); proc.wait(timeout=5)
            guard.wait(timeout=10)
            self.assertEqual(guard.returncode, 0)
            self.assertFalse(self.readable(L.WORK / 'alpha/file'))
            self.assertFalse(L.journal_path().exists())
        finally:
            proc.stdout.close()
            if proc.poll() is None:
                proc.kill(); proc.wait()
            if guard is not None and guard.poll() is None:
                guard.kill(); guard.wait()

    def test_request_and_mcp_arguments(self):
        req = {'projects': ['alpha', 'space and $quote'], 'all': False, 'agent': 'codex', 'mcp': ['plane'], 'plane': 'personal'}
        L.validate_request(req, self.cfg)
        cmd, paths = L.cli_command(req, self.cfg)
        self.assertIn('--add-dir', cmd)
        self.assertEqual(paths[1], str(L.WORK / 'space and $quote'))
        self.assertIn('PLANE_WORKSPACE_SLUG', ' '.join(cmd))
        for value in ('../etc', '/etc', '.', 'alpha/../beta'):
            with self.assertRaises(RuntimeError):
                L.validate_request(dict(req, projects=[value]), self.cfg)
        with self.assertRaises(RuntimeError):
            L.validate_request(dict(req, plane='not-configured'), self.cfg)
        with self.assertRaises(RuntimeError):
            L.validate_request(dict(req, projects=[], all=False), self.cfg)
        cmd, _ = L.cli_command(dict(req, agent='claude', mcp=[], plane=None), self.cfg)
        self.assertIn('--strict-mcp-config', cmd)
        self.assertEqual(json.loads(cmd[cmd.index('--mcp-config')+1]), {'mcpServers': {}})


if __name__ == '__main__':
    if os.geteuid() != 0:
        raise SystemExit('Run tests as root in Linux; fixtures use temporary numeric UIDs')
    for uid in (60101, 60102):
        try:
            pwd.getpwuid(uid)
        except KeyError:
            pass
        else:
            raise SystemExit(f'Test UID {uid} is assigned; refusing to run')
        if L.processes(uid):
            raise SystemExit(f'Test UID {uid} has running processes; refusing to run')
    unittest.main(verbosity=2)
