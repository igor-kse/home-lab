# Source: SonarQube.md
# Section: ### 15.3. Maintain configuration
# Block: 73. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo tar -czf "/srv/sonarqube/backups/sonarqube-config-$(date +%F-%H%M%S).tar.gz" \
  compose.yaml .env extensions
