# Source: GitLab-SSH-Windows.md
# Section: ## 3. Verify access and configure Git
# Block: 9. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
$gitSshCommand = '"' + $gitSsh.Replace('\', '/') + '"'
git -c "core.sshCommand=$gitSshCommand" clone git@gitlab-home:group/project.git
cd project
git config --local core.sshCommand $gitSshCommand
