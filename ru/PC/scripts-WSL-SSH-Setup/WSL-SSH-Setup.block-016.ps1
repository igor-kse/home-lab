# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
wsl -d homeLab -u root -- systemctl status ssh.service --no-pager -l
wsl -d homeLab -u root -- ss -lntp
wsl -d homeLab -u root -- journalctl -u ssh.service --since "3 minutes ago" --no-pager
wsl -d homeLab -u root -- ls -ld /home/engineer /home/engineer/.ssh /home/engineer/.ssh/authorized_keys
ssh-keygen -lf "$env:USERPROFILE\.ssh\homelab_engineer_v2.pub"
wsl -d homeLab -u root -- ssh-keygen -lf /home/engineer/.ssh/authorized_keys
