# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
wsl -d homeLab -u root -- ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
