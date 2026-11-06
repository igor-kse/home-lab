# VS Code for homeLab over Remote SSH

Updated November 6, 2026. Complete [SSH setup](WSL-SSH-Setup.md) first. The Windows command ssh homelab-engineer must work.

## Why Remote SSH

Windows drives are not automatically mounted in this setup. The WSL extension attempted to run a script from the Windows extension directory and failed with Failed to translate and /scripts/wslServer.sh: not found. Remote SSH successfully opened the project as engineer without enabling automount/interop.

## First connection

1. In local Windows VS Code, open Extensions with Ctrl+Shift+X.
2. Search for @id:ms-vscode-remote.remote-ssh and install Remote - SSH by Microsoft. WSL is a different extension.
3. Keep homeLab running as described in section 3 of the SSH guide.
4. Ctrl+Shift+P → Remote-SSH: Connect to Host → homelab-engineer.
5. Select Linux when asked.
6. Enter the v2 key passphrase if prompted. Loading it with Windows ssh-add first avoids the dialog.
7. Wait for VS Code Server installation and SSH: homelab-engineer status.
8. File → Open Folder → /builds/workspace/elinotify/backend. Open /builds/workspace to view all projects.

Choose the saved profile instead of pasting a long Windows SSH command into the host-name field. SSH user name cannot include the character \\ indicates an incorrectly parsed username; the config must say User engineer.

## Terminal and daily work

Terminal → New Terminal (Ctrl+Shift+backtick). In the VS Code terminal:

Script file: [VSCode-WSL-Setup.block-001.sh](scripts-VSCode-WSL-Setup/VSCode-WSL-Setup.block-001.sh).

```bash
whoami
pwd
```

Expect engineer and the opened project directory. Linux commands, Git and builds run in WSL. Run PowerShell commands in a separate Windows terminal.

Each day: start WSL keep-alive, check SSH if necessary, connect to homelab-engineer and open the project. A VS Code terminal is not a replacement for the Windows-side keep-alive. Restart keep-alive after Windows reboots or WSL terminates.

Launch agents separately through startAgent.ps1 as agent. Do not concurrently edit, build or switch branches in the project selected by the agent. Python/mise, language extensions and Docker/Testcontainers require separate setup.

For Tab completion in /builds/workspace, apply the [engineer ACL fix](launcher/first-run.md#tab-completion-and-listing-builds-as-engineer).

## Troubleshooting

| Symptom | Action |
| --- | --- |
| Connect to Host command missing | Install/enable Remote - SSH in local Windows VS Code |
| Initializing VS Code Server | Read Remote - SSH logs; the status alone does not identify the cause |
| Bad passphrase / repeated prompts | Check the key password and load it with Windows ssh-add |
| Connection refused | Check WSL keep-alive and ssh.service using the SSH guide |
| Failed to translate / wslServer.sh | An old WSL connection is being used; select the SSH profile |
| Empty settings window | Open a separate local window; use Preferences: Open User Settings (JSON) |

Open Ctrl+Shift+P → Remote-SSH: Show Log, or View → Output → Remote - SSH. The WSL log belongs to another connection.

If the UI does not display the log, find the latest file in Windows PowerShell:

Script file: [VSCode-WSL-Setup.block-002.ps1](scripts-VSCode-WSL-Setup/VSCode-WSL-Setup.block-002.ps1).

```powershell
$sshLog = Get-ChildItem -LiteralPath (Join-Path $env:APPDATA 'Code\logs') -Recurse -File |
    Where-Object { $_.Name -like '*Remote - SSH*' } |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1
if ($sshLog) {
    $sshLog.FullName
    Get-Content -LiteralPath $sshLog.FullName -Tail 100
} else {
    Write-Host 'Remote SSH log not found in the standard VS Code profile.'
}
```

Check its timestamp and host: with multiple windows, the newest log might belong to another connection. Do not publish secrets from diagnostic logs. In this session, the file revealed repeated Bad passphrase while the UI remained at Initializing.

Source: [VS Code Remote SSH](https://code.visualstudio.com/docs/remote/ssh).

