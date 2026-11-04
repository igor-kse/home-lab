# Source: Jenkins.md
# Section: ### 22.5. Check the result
# Block: 134. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker ps -a --filter name=jenkins --format 'table {{.Names}}\t{{.Status}}'
