# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
wsl -d homeLab -u root -- sh -c 'command -v sshd; ps -p 1 -o comm=; passwd -S engineer; ss -lntp'
Get-Command ssh, ssh-keygen, ssh-add
