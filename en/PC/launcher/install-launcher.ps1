#requires -Version 7.0
[CmdletBinding()]
param([ValidatePattern('^[A-Za-z0-9_-]+$')][string]$Distro = 'homeLab')
$ErrorActionPreference = 'Stop'
# Installs only root-owned helper/config. Does not create users, enable Docker,
# rename a distro, touch projects, or replace an existing registry.
$bundle = @{}
foreach ($name in @('launcher.py', 'registry.example.json')) {
    $bundle[$name] = [IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
}
$payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($bundle | ConvertTo-Json -Compress)))
$installCode = @'
import base64,fcntl,json,os,pathlib,stat,sys,time
if os.geteuid()!=0: raise SystemExit('Root required')
files=json.loads(base64.b64decode(sys.stdin.read()))
paths=['/usr/local/lib/homelab-launcher','/etc/homelab-launcher','/var/lib/homelab-launcher']
for name in paths:
 p=pathlib.Path(name)
 # Check ancestors BEFORE creating directories or touching files.
 for parent in reversed((p,*p.parents)):
  if parent.exists() or parent.is_symlink():
   s=parent.lstat()
   if not stat.S_ISDIR(s.st_mode) or s.st_uid!=0 or s.st_mode & 0o022:
    raise SystemExit('Untrusted install directory: '+str(parent))
 p.mkdir(parents=True,exist_ok=True,mode=0o700 if name.startswith('/var/') else 0o755)
state=pathlib.Path(paths[2])
lock=open(state/'session.lock','a')
try: fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
except BlockingIOError: raise SystemExit('A session is active; finish it first')
if (state/'active.json').exists(): raise SystemExit('Run -Recover with the installed helper first')
target=pathlib.Path(paths[0])/'launcher.py'
if target.is_symlink(): raise SystemExit('Refusing symlink helper')
if target.exists():
 backup=target.with_name('launcher.py.before-'+str(time.time_ns()))
 backup.write_bytes(target.read_bytes()); backup.chmod(0o600)
temp=target.with_name('launcher.py.new')
fd=os.open(temp,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o644)
with os.fdopen(fd,'w') as out: out.write(files['launcher.py'])
os.replace(temp,target)
config=pathlib.Path(paths[1])/'registry.json'
try:
 fd=os.open(config,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o644)
except FileExistsError:
 print('Existing registry preserved')
else:
 with os.fdopen(fd,'w') as out: out.write(files['registry.example.json'])
print('Helper installed. Configure registry, prepare users/workspace, then run startAgent.ps1 -Check.')
'@
$payload | & wsl.exe -d $Distro -u root --cd / -- /usr/bin/python3 -I -c $installCode
if ($LASTEXITCODE -ne 0) { throw 'Helper installation failed; see output above.' }
