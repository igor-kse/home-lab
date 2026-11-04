# GitLab SSH: Windows

> PowerShell/Bash blocks below are also saved in the `scripts-GitLab-SSH-Windows` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

Run these commands in PowerShell as your Windows user. This guide uses **Windows OpenSSH Client**. Windows and WSL have separate home directories, SSH configurations, and agents; preferably create separate keys for each environment.

## 1. Check the client and create keys

Script file: [GitLab-SSH-Windows.block-001.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-001.ps1).

```powershell
$gitSsh = "$env:WINDIR\System32\OpenSSH\ssh.exe"
& $gitSsh -V
New-Item -ItemType Directory -Path "$env:USERPROFILE\.ssh" -Force | Out-Null
```

If the client is missing, install **OpenSSH Client** through Windows Optional features. You do not need SSH Server to access GitLab.

If you already have keys, use their paths and skip generation. Do not confirm overwriting an existing key. Set a passphrase for new keys:

Script file: [GitLab-SSH-Windows.block-002.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-002.ps1).

```powershell
& "$env:WINDIR\System32\OpenSSH\ssh-keygen.exe" -t ed25519 -C "windows-home" -f "$env:USERPROFILE\.ssh\id_ed25519_gitlab_home"
```

Script file: [GitLab-SSH-Windows.block-003.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-003.ps1).

```powershell
& "$env:WINDIR\System32\OpenSSH\ssh-keygen.exe" -t ed25519 -C "windows-work" -f "$env:USERPROFILE\.ssh\id_ed25519_gitlab_work"
```

Copy each public key and add it to the **corresponding GitLab account**: avatar → **Edit profile → Access → SSH keys → Add new key**; the path depends on the version. Usage: Authentication or Authentication & Signing.

Script file: [GitLab-SSH-Windows.block-004.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-004.ps1).

```powershell
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_gitlab_home.pub" | Set-Clipboard
```

Script file: [GitLab-SSH-Windows.block-005.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-005.ps1).

```powershell
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_gitlab_work.pub" | Set-Clipboard
```

Work one key at a time: copy it, add it, then copy the next key. Do not upload private files without `.pub` or place them in repositories. When transferring an existing key, check NTFS permissions: other ordinary users must not have access to it.

## 2. Configure key selection

Open `%USERPROFILE%\.ssh\config`, a file **without a `.txt` extension**:

Script file: [GitLab-SSH-Windows.block-006.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-006.ps1).

```powershell
notepad "$env:USERPROFILE\.ssh\config"
```

Add the following without erasing existing settings. Replace the work hostname and verify the home SSH port against the Clone URL:

```sshconfig
Host gitlab-home 192.168.100.220
    HostName 192.168.100.220
    Port 2424
    User git
    IdentityFile ~/.ssh/id_ed25519_gitlab_home
    IdentitiesOnly yes
    ForwardAgent no

Host gitlab-work gitlab.company.example
    HostName gitlab.company.example
    Port 22
    User git
    IdentityFile ~/.ssh/id_ed25519_gitlab_work
    IdentitiesOnly yes
    ForwardAgent no
```

Here, `~` is the Windows home directory. `IdentityFile` is the private key. Do not add a shared IdentityFile under Host *: that may cause another key to be offered as well. For two accounts on the same GitLab server, use different aliases with the same HostName and different IdentityFile values.

## 3. Verify access and configure Git

On the first connection, verify the server fingerprint with the administrator or a trusted GitLab page. Expect a greeting with the correct username:

Script file: [GitLab-SSH-Windows.block-007.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-007.ps1).

```powershell
& $gitSsh -T gitlab-home
```

Script file: [GitLab-SSH-Windows.block-008.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-008.ps1).

```powershell
& $gitSsh -T gitlab-work
```

Git for Windows may use a different SSH client. Explicitly select the client you just tested **for this repository**:

Script file: [GitLab-SSH-Windows.block-009.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-009.ps1).

```powershell
$gitSshCommand = '"' + $gitSsh.Replace('\', '/') + '"'
git -c "core.sshCommand=$gitSshCommand" clone git@gitlab-home:group/project.git
cd project
git config --local core.sshCommand $gitSshCommand
```

In an existing repository:

Script file: [GitLab-SSH-Windows.block-010.ps1](scripts-GitLab-SSH-Windows/GitLab-SSH-Windows.block-010.ps1).

```powershell
git config --local core.sshCommand $gitSshCommand
git remote -v
git remote set-url origin git@gitlab-work:group/project.git
git fetch origin
```

Use the repository path from Clone with SSH and replace origin with the actual remote name. A URL using an alias takes its Port from the config; HTTPS URLs do not use SSH keys. If `ssh -T` succeeds but Git fails, check `git config --show-origin --get core.sshCommand` and the `GIT_SSH_COMMAND`/`GIT_SSH` environment variables, which may override the client.

For diagnostics, use `& $gitSsh -G gitlab-home` and `& $gitSsh -vT gitlab-home`. Without ssh-agent, the passphrase is requested when connecting. For optional caching, configure the Windows ssh-agent service using Microsoft's documentation; Git Bash ssh-agent is a separate environment.

References: [GitLab SSH](https://docs.gitlab.com/user/ssh/), [separate keys](https://docs.gitlab.com/user/ssh_advanced/), [Windows OpenSSH keys](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_keymanagement). For WSL, see the [Linux guide](GitLab-SSH-Linux.md).
