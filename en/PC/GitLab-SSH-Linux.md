# GitLab SSH: Linux / WSL

Goal: use a separate key for each GitLab host, selected automatically by hostname. In homeLab, run these commands **as engineer, without sudo**. Do not give the agent user your keys or SSH-agent socket.

## 1. Create keys

If you already have keys, use their paths and skip generation. Do not overwrite existing keys. For a new key pair, enter a passphrase when prompted:

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
ssh-keygen -t ed25519 -C "engineer-homeLab-home" -f ~/.ssh/id_ed25519_gitlab_home
```

```bash
ssh-keygen -t ed25519 -C "engineer-homeLab-work" -f ~/.ssh/id_ed25519_gitlab_work
```

Display the public keys and add each to the **corresponding GitLab account**: avatar → **Edit profile → Access → SSH keys → Add new key**; the exact path depends on the version. Select Authentication or Authentication & Signing as the usage type.

```bash
cat ~/.ssh/id_ed25519_gitlab_home.pub
```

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

```bash
chmod 600 ~/.ssh/config ~/.ssh/id_ed25519_gitlab_home ~/.ssh/id_ed25519_gitlab_work
```

`Host` matches the name in the Git URL; `HostName` is the actual address. `IdentityFile` points to the private key. Do not add a shared `IdentityFile` under `Host *`: identity entries may accumulate. For two accounts on the same server, create two aliases with the same HostName and use the appropriate alias in Git.

## 3. Verify access and connect a repository

On the first connection, verify the server fingerprint with the administrator or a trusted GitLab page before accepting it. Do not disable StrictHostKeyChecking.

```bash
ssh -T gitlab-home
```

```bash
ssh -T gitlab-work
```

Expect a GitLab greeting with the correct username; GitLab does not provide a regular SSH shell. Verify access to a particular repository through clone/fetch.

```bash
git clone git@gitlab-home:group/project.git
```

In an existing repository, first check the remote name—it is not necessarily origin—then update the appropriate remote:

```bash
git remote -v
git remote set-url origin git@gitlab-work:group/project.git
git fetch origin
```

Replace `group/project.git` with the path from Clone with SSH. A URL using an alias takes its Port from the config. HTTPS URLs do not use this SSH configuration. For diagnostics, use `ssh -G gitlab-home` to inspect effective settings and `ssh -vT gitlab-home` to see which key is offered. Review debug logs before sharing them.

Optionally cache passphrases for the current session:

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519_gitlab_home
ssh-add ~/.ssh/id_ed25519_gitlab_work
```

Keys also work without ssh-agent; you will be prompted for the passphrase when connecting. `git config user.name/user.email` sets commit authorship, not the SSH account.

References: [GitLab SSH](https://docs.gitlab.com/user/ssh/), [separate keys and aliases](https://docs.gitlab.com/user/ssh_advanced/). For Windows, see the [separate guide](GitLab-SSH-Windows.md).
