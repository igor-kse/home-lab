# Source: Docker.md
# Section: ## 3. Check to see if Docker has been installed before
# Block: 8. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
rpm -qa | grep -Ei 'docker|containerd|moby|podman' | sort
