# Source: Jenkins.md
# Section: ## 7. Create a Docker Compose configuration
# Block: 36. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo awk -F= '$1 == "JENKINS_HOST" {print $2}' /srv/jenkins/.env | xargs -I{} ip -4 addr show to {}/32
