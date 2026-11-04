# Source: first-run.md
# Section: ## Checks and the meaning of isolationReviewed
# Block: 4. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
$audit = @'
import runpy
m = runpy.run_path('/usr/local/lib/homelab-launcher/launcher.py', run_name='audit')
cfg = m['read_registry']()
cfg['isolationReviewed'] = True  # In-memory copy only, to check the remaining conditions.
eng, agent = m['users']()
m['preflight'](cfg, eng, agent)
print('Preflight passed; registry unchanged')
'@
wsl -d homeLab -u root -- /usr/bin/python3 -I -c $audit
