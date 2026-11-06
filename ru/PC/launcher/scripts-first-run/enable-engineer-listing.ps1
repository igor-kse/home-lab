# Run from Windows PowerShell after finishing active launcher sessions.
# Permit engineer to list /builds for shell completion, without write access.
wsl -d homeLab -u root -- setfacl -m u:engineer:r-x /builds
if ($LASTEXITCODE -ne 0) { throw 'Could not update engineer ACL on /builds' }
wsl -d homeLab -u root -- getfacl -p /builds
