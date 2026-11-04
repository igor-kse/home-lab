# Source: SonarQube.md
# Section: ### 15.2. Сделать database dump
# Block: 71. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo sh -c 'docker exec postgres-main pg_dumpall \
  -U postgres \
  --globals-only \
  > /srv/postgres-main/backups/globals-$(date +%F-%H%M%S).sql'
