# Source: Plane.md
# Section: ### 3.4. Check out the firewalld
# Block: 14. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo firewall-cmd --get-zone-of-interface=$(ip route show default | awk '/default/ {print $5; exit}')
