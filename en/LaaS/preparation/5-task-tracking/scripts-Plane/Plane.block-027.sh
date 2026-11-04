# Source: Plane.md
# Section: ## 5. Download the Official Community Installer
# Block: 27. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sed -i.bak 's|APP_RELEASE=$(checkLatestRelease)|APP_RELEASE=v1.4.2|' setup.sh
