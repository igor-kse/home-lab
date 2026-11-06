# Source: ../WSL-SSH-Setup.md; read the surrounding instructions before running this step.
ssh -p 22222 -i "$env:USERPROFILE\.ssh\homelab_engineer_v2" -o IdentitiesOnly=yes -o ForwardAgent=no engineer@127.0.0.1
