# Source: WSL-migration-from-legacy.md
# Section: ## 7. Проверить Docker: обязательная развилка
# Block: 10. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
id
printenv DOCKER_HOST DOCKER_CONTEXT SSH_AUTH_SOCK
docker version
