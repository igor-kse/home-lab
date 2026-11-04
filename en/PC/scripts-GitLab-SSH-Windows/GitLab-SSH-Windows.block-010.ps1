# Source: GitLab-SSH-Windows.md
# Section: ## 3. Verify access and configure Git
# Block: 10. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
git config --local core.sshCommand $gitSshCommand
git remote -v
git remote set-url origin git@gitlab-work:group/project.git
git fetch origin
