# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
test ! -e /etc/ssh/sshd_config.d/00-homelab.conf && cat > /etc/ssh/sshd_config.d/00-homelab.conf <<'EOF'
Port 22222
ListenAddress 127.0.0.1
PermitRootLogin no
AllowUsers engineer
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
AllowAgentForwarding no
X11Forwarding no
AllowTcpForwarding local
GatewayPorts no
EOF
