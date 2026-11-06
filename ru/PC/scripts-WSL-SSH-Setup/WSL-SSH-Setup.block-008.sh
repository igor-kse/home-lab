# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
apt update
apt install openssh-server
systemctl disable --now ssh.socket
systemctl stop ssh.service
