local f = require('functions')

local command = vim.api.nvim_create_user_command --[[@type function]]

command('GHBuildExpo', f.trigger_expo_build, { desc = 'Build eh-mobile-pro with Expo' })

command(
  'GHBuildAndRunE2EIOS',
  f.trigger_build_and_run_e2e_test('ios'),
  { desc = 'Build and run eh-mobile-pro E2E iOS' }
)
command(
  'GHBuildAndRunE2EAndroid',
  f.trigger_build_and_run_e2e_test('android'),
  { desc = 'Build and run eh-mobile-pro E2E Android' }
)
command('GHRunE2EIOS', f.trigger_run_e2e_test('ios'), { desc = 'Run eh-mobile-pro E2E iOS' })
command('GHRunE2EAndroid', f.trigger_run_e2e_test('android'), { desc = 'Run eh-mobile-pro E2E Android' })

command('GHOpen', f.open_my_github, { desc = 'Open GitHub' })
command('GHOpenPR', f.open_github_pr, { desc = 'Open GitHub PR' })
command('GHCommentPR', f.comment_on_pr, { desc = 'Comment on current GitHub PR' })

command('GHOpenPRList', function(opts)
  -- Only parse args if provided
  if opts.args and opts.args ~= '' then
    local args = vim.split(opts.args, '%s+')
    local project = args[1]
    local author = args[2]
    f.open_github_author_pr_list(project, author)
  else
    -- No args: trigger interactive pickers
    f.open_github_author_pr_list()
  end
end, { nargs = '*', desc = 'Open GitHub PR List (interactive or with args)' })

command('GHOpenWorkflows', f.open_github_workflow, { desc = 'Open GitHub Workflows' })
command('GHPRNumber', f.get_pr_number, { desc = 'Get GitHub PR Number' })

command('ClaudeUsage', function()
  vim.ui.open('https://claude.ai/settings/usage')
end, { desc = 'Open Claude AI usage dashboard' })

command('VPN', function()
  vim.ui.open('https://vpn.staging.ehrocks.com')
end, { desc = 'Open Staging VPN' })

command('GBranch', f.create_branch_from_default, { desc = 'Create a new branch from origin default branch' })

command('RenameLastVideo', f.rename_last_video, { desc = 'Rename the latest recording video' })
command('RenameLastScreenshot', f.rename_last_screenshot, { desc = 'Rename the latest screenshot' })
command(
  'CopyLastScreenshotPath',
  f.copy_last_screenshot_path,
  { desc = 'Copy the latest screenshot path to clipboard' }
)

command('StartEmulator', function()
  vim.fn.system('start_emulator &')
  vim.notify('Starting Android Emulator...', vim.log.levels.INFO)
end, { desc = 'Start Android Emulator' })
