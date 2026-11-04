# Source: Plane.md
# Section: ## 7. Настроить Plane
# Block: 36. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
grep -E '^(SECRET_KEY|LIVE_SERVER_SECRET_KEY|POSTGRES_PASSWORD|RABBITMQ_PASSWORD|AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY)=$' /srv/plane/plane-app/plane.env
