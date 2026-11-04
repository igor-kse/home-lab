# Source: Plane.md
# Section: ### 13.1. Create an application backup
# Block: 65. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
find /srv/plane/plane-app/backup -mindepth 1 -maxdepth 2 -type f -printf '%TY-%Tm-%Td %TH:%TM %p\n' | sort
