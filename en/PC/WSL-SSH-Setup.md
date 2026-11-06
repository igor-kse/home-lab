# SSH access to homeLab as engineer

Updated November 6, 2026. Follow the [base WSL setup](WSL-setup.md) first, then [VS Code setup](VSCode-WSL-Setup.md).

Windows connects to engineer in Ubuntu WSL at 127.0.0.1:22222. Private keys stay on Windows; Windows drive automount and interop remain disabled. Agents still run separately as agent through the launcher.

Confirmed during setup: login using the replacement key, opening the project in VS Code, and SSH stopping after the WSL terminal closed. Background keep-alive below provides a way to work without that terminal. Docker/Testcontainers and mise are separate tasks.

## 1. Inspect the environment

Run PowerShell commands at a PS prompt. An engineer@... prompt means Linux; exit returns from SSH to PowerShell.

Script file: [WSL-SSH-Setup.block-001.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-001.ps1).

```powershell
wsl -d homeLab -u root -- sh -c 'command -v sshd; ps -p 1 -o comm=; passwd -S engineer; ss -lntp'
Get-Command ssh, ssh-keygen, ssh-add
```

The observed init was systemd and sshd was initially absent. Engineer had password status P. If status is L or SSH is already configured, inspect the existing setup before changing it. Do not automatically unlock accounts or replace existing SSH configuration. Engineer does not need sudo for these instructions: administrative commands use Windows wsl -u root.

## 2. Enable localhost forwarding

In Windows PowerShell:

Script file: [WSL-SSH-Setup.block-002.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-002.ps1).

```powershell
notepad "$env:USERPROFILE\.wslconfig"
```

For the existing NAT mode, change only localhostForwarding in the existing section:

```ini
[wsl2]
networkingMode=nat
localhostForwarding=true
```

Preserve other settings and do not duplicate the section. Do not apply this NAT recipe blindly to mirrored networking. Save work and end agent sessions before applying:

Script file: [WSL-SSH-Setup.block-003.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-003.ps1).

```powershell
wsl --shutdown
```

This stops all WSL distributions and can affect Docker Desktop.

## 3. Keep WSL running

Systemd services alone do not keep WSL alive. During setup, short wsl commands started the distribution, then SSH shut down cleanly and Windows received Connection refused.

For diagnosis, leave a wsl -d homeLab -u engineer terminal open. For daily use, start a hidden process from PowerShell:

Script file: [WSL-SSH-Setup.block-004.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-004.ps1).

```powershell
Start-Process -FilePath wsl.exe -ArgumentList '-d','homeLab','-u','engineer','--','sleep','infinity' -WindowStyle Hidden
```

Run once after Windows starts or WSL has stopped, not on every connection. PowerShell can then close. This is neither Windows autostart nor a watchdog; repeat after WSL terminates.

## 4. Create a Windows key

The working key in this installation is homelab_engineer_v2. Skip generation if it already works.

Script file: [WSL-SSH-Setup.block-005.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-005.ps1).

```powershell
if (Test-Path "$env:USERPROFILE\.ssh\homelab_engineer_v2") { throw 'Key already exists; reuse it or choose a new filename' }
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\homelab_engineer_v2" -C "Windows-to-homeLab-engineer-v2"
```

Set a passphrase and save it in your password manager. It is distinct from your Windows/engineer password. Do not overwrite an existing key. Append the public key once:

Script file: [WSL-SSH-Setup.block-006.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-006.ps1).

```powershell
Get-Content "$env:USERPROFILE\.ssh\homelab_engineer_v2.pub" |
    wsl -d homeLab -u engineer -- sh -c 'umask 077; mkdir -p ~/.ssh; tr -d "\r" >> ~/.ssh/authorized_keys; chmod 700 ~/.ssh; chmod 600 ~/.ssh/authorized_keys'
```

Never copy the private file without .pub into WSL.

## 5. Install the SSH server

From PowerShell, open a root Linux shell:

Script file: [WSL-SSH-Setup.block-007.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-007.ps1).

```powershell
wsl -d homeLab -u root
```

The next commands are Bash inside WSL, for a new installation:

Script file: [WSL-SSH-Setup.block-008.sh](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-008.sh).

```bash
apt update
apt install openssh-server
systemctl disable --now ssh.socket
systemctl stop ssh.service
```

Create the configuration only if absent; edit the existing file when reconfiguring:

Script file: [WSL-SSH-Setup.block-009.sh](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-009.sh).

```bash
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
```

Local TCP forwarding is required by Remote SSH. Validate and start:

Script file: [WSL-SSH-Setup.block-010.sh](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-010.sh).

```bash
/usr/sbin/sshd -t && systemctl enable --now ssh.service
/usr/sbin/sshd -T | grep -E '^(port|listenaddress|allowusers|passwordauthentication|kbdinteractiveauthentication|permitrootlogin|allowtcpforwarding) '
ss -lntp
```

Expect port 22222, a listener only on 127.0.0.1:22222, AllowUsers engineer, and password/root login disabled. After changing a running service, validate with sshd -t and run systemctl restart ssh.service. Return to PowerShell with exit.

## 6. Test login and save the profile

Script file: [WSL-SSH-Setup.block-011.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-011.ps1).

```powershell
ssh -p 22222 -i "$env:USERPROFILE\.ssh\homelab_engineer_v2" -o IdentitiesOnly=yes -o ForwardAgent=no engineer@127.0.0.1
```

On the first connection, compare the server fingerprint with this command in another PowerShell:

Script file: [WSL-SSH-Setup.block-012.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-012.ps1).

```powershell
wsl -d homeLab -u root -- ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

After login, whoami must report engineer. Do not run the Windows SSH command again inside Linux. Exit, then edit the Windows SSH config:

Script file: [WSL-SSH-Setup.block-013.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-013.ps1).

```powershell
notepad "$env:USERPROFILE\.ssh\config"
```

Keep existing GitLab entries. If the file ends with Match all, append:

```sshconfig
Host homelab-engineer
    HostName 127.0.0.1
    Port 22222
    User engineer
    IdentityFile C:/Users/Igor/.ssh/homelab_engineer_v2
    IdentitiesOnly yes
    ForwardAgent no
```

The path assumes the Windows username Igor; adjust for another user.

Script file: [WSL-SSH-Setup.block-014.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-014.ps1).

```powershell
ssh homelab-engineer
```

## 7. Passphrases and Windows SSH-agent

Load the key to avoid the VS Code passphrase dialog:

Script file: [WSL-SSH-Setup.block-015.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-015.ps1).

```powershell
ssh-add "$env:USERPROFILE\.ssh\homelab_engineer_v2"
ssh-add -l
```

Expect Identity added. If the service is unavailable, inspect Get-Service ssh-agent. Start it from administrator PowerShell with Start-Service ssh-agent; if disabled, first use Set-Service ssh-agent -StartupType Manual. Add the key from your normal user session. Keep ForwardAgent no: the Windows agent is not forwarded into WSL.

For Bad passphrase, check layout, Caps Lock and the passphrase with ssh-keygen -y -f "$env:USERPROFILE\.ssh\homelab_engineer_v2". Never share the private key or passphrase; public-key output is safe to share.

When rotating keys, verify the new login first. Then remove only the old public-key entry from engineer's authorized_keys, unload it with ssh-add -d, and delete the old Windows key pair. Comments can repeat: compare fingerprints, especially if v2 was overwritten. Access remains authorized while its public key is in authorized_keys.

## 8. Troubleshooting and stopping

| Symptom | Check |
| --- | --- |
| Connection refused | WSL keep-alive, active SSH listener, applied localhostForwarding=true |
| Bad passphrase | Windows private-key password; no server authentication has occurred |
| Permission denied (publickey) | IdentityFile, fingerprints, ownership/permissions and SSH journal |
| :USERPROFILE path missing | A PowerShell command was run in Bash |
| Closing the terminal disconnects everything | Start background keep-alive from section 3 |

From PowerShell:

Script file: [WSL-SSH-Setup.block-016.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-016.ps1).

```powershell
wsl -d homeLab -u root -- systemctl status ssh.service --no-pager -l
wsl -d homeLab -u root -- ss -lntp
wsl -d homeLab -u root -- journalctl -u ssh.service --since "3 minutes ago" --no-pager
wsl -d homeLab -u root -- ls -ld /home/engineer /home/engineer/.ssh /home/engineer/.ssh/authorized_keys
ssh-keygen -lf "$env:USERPROFILE\.ssh\homelab_engineer_v2.pub"
wsl -d homeLab -u root -- ssh-keygen -lf /home/engineer/.ssh/authorized_keys
```

Expect engineer ownership, home/.ssh mode 700 and authorized_keys mode 600. After saving work and ending agent sessions, explicitly stop homeLab with:

Script file: [WSL-SSH-Setup.block-017.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-017.ps1).

```powershell
wsl --terminate homeLab
```

This terminates the IDE backend and all homeLab processes. Do not add it to ordinary launcher cleanup.

Sources: [WSL networking](https://learn.microsoft.com/en-us/windows/wsl/networking), [systemd and WSL lifetime](https://learn.microsoft.com/en-us/windows/wsl/systemd).

