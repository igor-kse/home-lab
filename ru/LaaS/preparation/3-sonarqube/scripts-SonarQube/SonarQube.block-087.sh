# Source: SonarQube.md
# Section: ### 17.2. Ошибка прав на каталогах
# Block: 87. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo chown -R 1000:1000 /srv/sonarqube/{data,extensions,logs}
