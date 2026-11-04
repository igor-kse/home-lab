# Source: Jenkins.md
# Section: ## 16. Проверить автозапуск после перезагрузки
# Block: 97. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
cd /srv/jenkins && sudo docker compose --profile agent ps
