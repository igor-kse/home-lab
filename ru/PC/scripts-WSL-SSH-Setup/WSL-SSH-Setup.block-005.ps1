# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
if (Test-Path "$env:USERPROFILE\.ssh\homelab_engineer_v2") { throw 'Key already exists; reuse it or choose a new filename' }
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\homelab_engineer_v2" -C "Windows-to-homeLab-engineer-v2"
