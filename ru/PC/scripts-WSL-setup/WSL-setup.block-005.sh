# Source: WSL-setup.md
# Section: ## 3. Системная подготовка
# Block: 5. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
whoami
apt update
apt install ca-certificates curl git jq unzip zip build-essential iproute2 openssh-client bubblewrap acl openjdk-21-jdk
id engineer
