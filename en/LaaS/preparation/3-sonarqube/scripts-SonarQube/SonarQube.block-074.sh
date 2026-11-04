# Source: SonarQube.md
# Section: ### 15.3. Maintain configuration
# Block: 74. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo tar -tzf "$(sudo find /srv/sonarqube/backups -maxdepth 1 -name 'sonarqube-config-*.tar.gz' -printf '%T@ %p\n' | sort -nr | head -n1 | cut -d' ' -f2-)"
