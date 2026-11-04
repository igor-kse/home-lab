# Source: Plane.md
# Section: ### 3.2. Проверить Docker
# Block: 9. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker info --format '{{.DockerRootDir}}'
