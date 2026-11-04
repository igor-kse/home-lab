# Source: Plane.md
# Section: ### 15.2. Web UI открывается с неправильными redirects
# Block: 78. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
grep -E '^(APP_DOMAIN|LISTEN_HTTP_PORT|LISTEN_HTTPS_PORT|WEB_URL|CORS_ALLOWED_ORIGINS|DEBUG)=' plane.env
