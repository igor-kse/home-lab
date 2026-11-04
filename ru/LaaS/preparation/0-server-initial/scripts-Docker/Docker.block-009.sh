# Source: Docker.md
# Section: ## 4. Удалить только конфликтующие старые пакеты
# Block: 9. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo dnf remove --assumeno docker docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine
