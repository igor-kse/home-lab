# Run in Windows PowerShell 7; see first-run.md for interpretation.
$checks = @'
id
for p in /home/engineer /mnt/c/Windows /mnt/e; do
  if test -r "$p"; then echo "READABLE: $p"; else echo "READ_BLOCKED_OR_ABSENT: $p"; fi
  if test -x "$p"; then echo "TRAVERSABLE: $p"; else echo "TRAVERSE_BLOCKED_OR_ABSENT: $p"; fi
done
if cd /home/engineer 2>/dev/null; then echo HOME_ENTRY_ALLOWED; else echo HOME_ENTRY_BLOCKED; fi
if test -r /proc/sys/fs/binfmt_misc/WSLInterop; then cat /proc/sys/fs/binfmt_misc/WSLInterop; else echo INTEROP_ENTRY_ABSENT; fi
command -v cmd.exe powershell.exe || true
findmnt -rn -t drvfs,9p -o TARGET,FSTYPE
printenv SSH_AUTH_SOCK DOCKER_HOST DOCKER_CONTEXT || true
'@
wsl -d homeLab -u agent -- sh -c $checks
