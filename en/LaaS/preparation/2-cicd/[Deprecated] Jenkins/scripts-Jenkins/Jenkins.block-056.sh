# Source: Jenkins.md
# Section: ### 11.2. Record an agent secret
# Block: 56. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo stat -c '%a %U:%G %n' /srv/jenkins/.env
