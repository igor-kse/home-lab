# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
/usr/sbin/sshd -t && systemctl enable --now ssh.service
/usr/sbin/sshd -T | grep -E '^(port|listenaddress|allowusers|passwordauthentication|kbdinteractiveauthentication|permitrootlogin|allowtcpforwarding) '
ss -lntp
