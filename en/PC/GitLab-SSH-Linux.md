# GitLab SSH: Linux / WSL

> PowerShell/Bash blocks below are also saved in the `scripts-GitLab-SSH-Linux` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

Goal: use a separate key for each GitLab host, selected automatically by hostname. In homeLab, run these commands **as engineer, without sudo**. Do not give the agent user your keys or SSH-agent socket.

## 1. Create keys

If you already have keys, use their paths and skip generation. Do not overwrite existing keys. For a new key pair, enter a passphrase when prompted:

Script file: [GitLab-SSH-Linux.block-001.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-001.sh).

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
ssh-keygen -t ed25519 -C "engineer-homeLab-home" -f ~/.ssh/id_ed25519_gitlab_home
```

Script file: [GitLab-SSH-Linux.block-002.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-002.sh).

```bash
ssh-keygen -t ed25519 -C "engineer-homeLab-work" -f ~/.ssh/id_ed25519_gitlab_work
```

Display the public keys and add each to the **corresponding GitLab account**: avatar → **Edit profile → Access → SSH keys → Add new key**; the exact path depends on the version. Select Authentication or Authentication & Signing as the usage type.

Script file: [GitLab-SSH-Linux.block-003.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-003.sh).

```bash
cat ~/.ssh/id_ed25519_gitlab_home.pub
```

Script file: [GitLab-SSH-Linux.block-004.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-004.sh).

```bash
cat ~/.ssh/id_ed25519_gitlab_work.pub
```

A file without `.pub` is private. Do not upload it to GitLab or store it in `/builds/workspace`.

## 2. Configure key selection

Add these blocks to `~/.ssh/config`, preserving any existing settings. Replace the work hostname `gitlab.company.example` with your actual host. Check the home server address and SSH port against its Clone URL: this example uses our GitLab at `192.168.100.220:2424`, not its HTTP port.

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

Script file: [GitLab-SSH-Linux.block-005.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-005.sh).

```bash
chmod 600 ~/.ssh/config ~/.ssh/id_ed25519_gitlab_home ~/.ssh/id_ed25519_gitlab_work
```

`Host` matches the name in the Git URL; `HostName` is the actual address. `IdentityFile` points to the private key. Do not add a shared `IdentityFile` under `Host *`: identity entries may accumulate. For two accounts on the same server, create two aliases with the same HostName and use the appropriate alias in Git.

## 3. Verify access and connect a repository

On the first connection, verify the server fingerprint with the administrator or a trusted GitLab page before accepting it. Do not disable StrictHostKeyChecking.

Script file: [GitLab-SSH-Linux.block-006.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-006.sh).

```bash
ssh -T gitlab-home
```

Script file: [GitLab-SSH-Linux.block-007.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-007.sh).

```bash
ssh -T gitlab-work
```

Expect a GitLab greeting with the correct username; GitLab does not provide a regular SSH shell. Verify access to a particular repository through clone/fetch.

Script file: [GitLab-SSH-Linux.block-008.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-008.sh).

```bash
git clone git@gitlab-home:group/project.git
```

In an existing repository, first check the remote name—it is not necessarily origin—then update the appropriate remote:

Script file: [GitLab-SSH-Linux.block-009.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-009.sh).

```bash
git remote -v
git remote set-url origin git@gitlab-work:group/project.git
git fetch origin
```

Replace `group/project.git` with the path from Clone with SSH. A URL using an alias takes its Port from the config. HTTPS URLs do not use this SSH configuration. For diagnostics, use `ssh -G gitlab-home` to inspect effective settings and `ssh -vT gitlab-home` to see which key is offered. Review debug logs before sharing them.

Optionally cache passphrases for the current session:

Script file: [GitLab-SSH-Linux.block-010.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-010.sh).

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519_gitlab_home
ssh-add ~/.ssh/id_ed25519_gitlab_work
```

Keys also work without ssh-agent; you will be prompted for the passphrase when connecting. `git config user.name/user.email` sets commit authorship, not the SSH account.

References: [GitLab SSH](https://docs.gitlab.com/user/ssh/), [separate keys and aliases](https://docs.gitlab.com/user/ssh_advanced/). For Windows, see the [separate guide](GitLab-SSH-Windows.md).
