# Source: Postgres-main.md
# Section: ### 7.2. Check the mode of publication of the port
# Block: 41. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker inspect postgres-main --format '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}'
