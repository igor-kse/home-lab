# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
Get-Content "$env:USERPROFILE\.ssh\homelab_engineer_v2.pub" |
    wsl -d homeLab -u engineer -- sh -c 'umask 077; mkdir -p ~/.ssh; tr -d "\r" >> ~/.ssh/authorized_keys; chmod 700 ~/.ssh; chmod 600 ~/.ssh/authorized_keys'
