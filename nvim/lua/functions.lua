local M = {}

local org = os.getenv('EH_ORG')
local repo = os.getenv('EH_MOBILE_PRO_REPO')
local user = os.getenv('GITHUB_USERNAME')

local function get_absolute_path_current_working_directory()
  return vim.api.nvim_buf_get_name(0)
end

local function get_absolute_path_current_buffer()
  return vim.api.nvim_buf_get_name(0)
end

local function get_relative_path_current_buffer()
  return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':.')
end

local function get_current_branch()
  return vim.fn.systemlist('git rev-parse --abbrev-ref HEAD')[1]
end

function M.get_pr_number()
  local branch = get_current_branch()
  local pr_number = vim.trim(vim.fn.system({ 'gh', 'pr', 'view', branch, '--json', 'number', '--jq', '.number' }))

  if vim.v.shell_error == 0 and pr_number ~= '' then
    return pr_number
  end

  return nil
end

--- Rename the most recently modified file matching an extension in ~/Pictures/screenshots
---@param ext string File extension without the dot (e.g. 'mov', 'png')
---@param label string Human-readable label for notifications (e.g. 'recording video', 'screenshot')
---@param ext string File extension without the dot (e.g. 'mov', 'png')
---@param label string Human-readable label for notifications (e.g. 'recording video', 'screenshot')
---@return string|nil
local function get_latest_screenshot_file(ext, label)
  local dir = vim.fn.expand('~/Pictures/screenshots')
  local files = vim.fn.glob(dir .. '/*.' .. ext, false, true)

  if vim.tbl_isempty(files) then
    vim.notify(string.format('No %s found ❌', label), vim.log.levels.ERROR)
    return nil
  end

  table.sort(files, function(a, b)
    return vim.fn.getftime(a) > vim.fn.getftime(b)
  end)
  return files[1]
end

local function rename_latest_screenshot_file(ext, label)
  local latest = get_latest_screenshot_file(ext, label)
  if not latest then
    return
  end

  vim.ui.input({ prompt = string.format('New name for latest %s: ', label) }, function(name)
    if not name or vim.trim(name) == '' then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    local destination = string.format('%s/%s.%s', vim.fn.fnamemodify(latest, ':h'), vim.trim(name), ext)
    local ok, err = os.rename(latest, destination)

    if ok then
      vim.notify(string.format('Renamed %s!', label), vim.log.levels.INFO)
    else
      vim.notify(string.format('Failed to rename %s: %s', label, err), vim.log.levels.ERROR)
    end
  end)
end

function M.rename_last_video()
  rename_latest_screenshot_file('mov', 'recording video')
end

function M.rename_last_screenshot()
  rename_latest_screenshot_file('png', 'screenshot')
end

function M.copy_last_screenshot_path()
  local latest = get_latest_screenshot_file('png', 'screenshot')
  if not latest then
    return
  end

  vim.fn.setreg('+', latest)
  vim.notify(' ' .. latest .. ' copied to clipboard 󰸞 ')
end

function M.comment_on_pr()
  local branch = get_current_branch()

  vim.ui.input({ prompt = 'PR comment: ' }, function(body)
    if not body or vim.trim(body) == '' then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    local result = vim.fn.system({ 'gh', 'pr', 'comment', branch, '--body', body })
    if vim.v.shell_error == 0 then
      vim.notify('Comment posted 󰸞 ', vim.log.levels.INFO)
    else
      vim.notify('Failed to post comment: ' .. result, vim.log.levels.ERROR)
    end
  end)
end

function M.open_my_github()
  vim.fn.system({ 'open', 'https://github.com/phuongthuan' })
end

function M.open_github_pr()
  local branch = get_current_branch()
  local pr_url_id = vim.trim(vim.fn.system({ 'gh', 'pr', 'view', branch, '--json', 'url', '--jq', '.url' }))
  local pr_list_url = string.format('https://github.com/%s/%s/pulls/%s', org, repo, user)

  if vim.v.shell_error == 0 and pr_url_id ~= '' then
    vim.fn.system({ 'open', pr_url_id })
  else
    vim.fn.system({ 'open', pr_list_url })
    vim.notify('No PR found!, opening PR list ...', vim.log.levels.WARN)
  end
end

function M.open_github_author_pr_list(project, author)
  local default_project = os.getenv('EH_DEFAULT_PROJECT') or 'eh-mobile-pro'
  local default_author = os.getenv('GITHUB_USERNAME')

  -- Common EH projects
  local projects = {
    'eh-mobile-pro',
    'employment-hero',
    'application-infrastructure',
    'frontend-core',
    'ebf-swag-personal',
    'heroai',
  }

  -- If called without arguments, show interactive pickers
  if not project and not author then
    -- Prompt for project
    vim.ui.select(projects, {
      prompt = 'Select project:',
      format_item = function(item)
        return item == default_project and item .. ' (default)' or item
      end,
    }, function(selected_project)
      if not selected_project then
        return
      end

      -- Prompt for author
      vim.ui.input({
        prompt = 'Enter author username (leave empty for default): ',
        default = '',
      }, function(input_author)
        if input_author == nil then
          return -- User cancelled
        end

        local target_project = selected_project
        local target_author = input_author ~= '' and input_author or default_author

        local url = string.format('https://github.com/thinkei/%s/pulls/%s', target_project, target_author)
        vim.fn.system({ 'open', url })
      end)
    end)
  else
    -- Use provided values or defaults (for programmatic calls)
    local target_project = project and project ~= '' and project or default_project
    local target_author = author and author ~= '' and author or default_author

    local url = string.format('https://github.com/thinkei/%s/pulls/%s', target_project, target_author)

    vim.fn.system({ 'open', url })
  end
end

function M.open_github_workflow(workflow_file)
  local url
  if workflow_file then
    -- Open specific workflow file
    url = string.format('https://github.com/%s/%s/actions/workflows/%s', 'Thinkei', repo, workflow_file)
  else
    -- Open all workflows filtered by actor
    url = string.format('https://github.com/%s/%s/actions?query=actor%%3A%s', 'Thinkei', repo, user)
  end
  vim.fn.system({ 'open', url })
end

--- Trigger Mobile build and run E2E test workflow
--- Workflow refs:
---   - iOS: .github/workflows/build_and_run_ios_e2e.yml
---   - Android: .github/workflows/build_and_run_android_e2e.yml
---@param platform 'ios'|'android'
---@return function
function M.trigger_build_and_run_e2e_test(platform)
  local workflow_files = {
    ios = 'build_and_run_ios_e2e.yml',
    android = 'build_and_run_android_e2e.yml',
  }

  return function()
    local current_branch = get_current_branch()
    local workflow_file = workflow_files[platform]

    if vim.v.shell_error ~= 0 then
      vim.notify('Failed to get current branch', vim.log.levels.ERROR)
      return
    end

    local build_only_choice = vim.fn.confirm('Build only?', '1 Yes\n2 No', 2)
    if build_only_choice == 0 then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    local smoke_only_choice = vim.fn.confirm('Smoke tests only?', '1 Yes\n2 No', 2)
    if smoke_only_choice == 0 then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    local build_only = build_only_choice == 1 and 'true' or 'false'
    local smoke_only = smoke_only_choice == 1 and 'true' or 'false'

    local cmd = {
      'gh',
      'workflow',
      'run',
      workflow_file,
      '--ref',
      current_branch,
      '--field',
      'build_only=' .. build_only,
      '--field',
      'smoke_only=' .. smoke_only,
    }

    print(string.format('Triggering build and run E2E %s for branch=%s', platform, current_branch))

    local result = vim.fn.system(cmd)
    if vim.v.shell_error == 0 then
      vim.notify('Workflow triggered successfully 󰸞 ', vim.log.levels.INFO)
      M.open_github_workflow(workflow_file)
    else
      vim.notify('Failed to trigger workflow: ' .. result, vim.log.levels.ERROR)
    end
  end
end

--- Trigger run Mobile E2E test workflow with Maestro
--- Supports suite input to run specific test suites
--- Workflow refs:
---   - iOS: .github/workflows/run_maestro_ios_hr_workzone.yml
---   - Android: .github/workflows/run_maestro_android_hr_workzone.yml
---@param platform 'ios'|'android'
---@return function
function M.trigger_run_e2e_test(platform)
  local workflow_files = {
    ios = 'run_maestro_ios_hr_workzone.yml',
    android = 'run_maestro_android_hr_workzone.yml',
  }

  return function()
    local current_branch = get_current_branch()
    local workflow_file = workflow_files[platform]

    if vim.v.shell_error ~= 0 then
      vim.notify('Failed to get current branch', vim.log.levels.ERROR)
      return
    end

    -- Prompt for maestro branch
    local selected_build_branch =
      vim.fn.confirm('Download latest build from branch:', '1 development\n2 current\n3 master', 1)
    local branch_map = { 'development', current_branch, 'master' }
    local build_branch = branch_map[selected_build_branch]

    if not build_branch then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    local smoke_only_choice = vim.fn.confirm('Smoke tests only?', '1 Yes\n2 No', 2)
    if smoke_only_choice == 0 then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    local rerun_choice = vim.fn.confirm('Automatically rerun failed jobs?', '1 Yes\n2 No', 2)
    if rerun_choice == 0 then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    local smoke_only = smoke_only_choice == 1 and 'true' or 'false'
    local enable_automatic_rerun = rerun_choice == 1 and 'true' or 'false'

    local cmd = {
      'gh',
      'workflow',
      'run',
      workflow_file,
      '--ref',
      current_branch,
      '--field',
      'maestro_build_branch=' .. build_branch,
      '--field',
      'smoke_only=' .. smoke_only,
      '--field',
      'enable_automatic_rerun=' .. enable_automatic_rerun,
    }

    -- Prompt for suites (optional)
    vim.ui.input({
      prompt = 'Suite keys (comma-separated, leave empty for all): ',
      default = '',
    }, function(suites)
      if suites == nil then
        vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
        return
      end

      -- Add suites field if provided
      if vim.trim(suites) ~= '' then
        table.insert(cmd, '--field')
        table.insert(cmd, 'suites=' .. suites)
      end

      local result = vim.fn.system(cmd)
      if vim.v.shell_error == 0 then
        M.open_github_workflow(workflow_file)
      else
        vim.notify('Failed to trigger workflow: ' .. result, vim.log.levels.ERROR)
      end
    end)
  end
end

function M.trigger_expo_build()
  local branch = get_current_branch()

  if vim.v.shell_error ~= 0 then
    vim.notify('Failed to get current branch', vim.log.levels.ERROR)
    return
  end

  -- Prompt for platform
  local platform_choice = vim.fn.confirm('Select platform:', '1 iOS\n2 Android\n3 All', 1)
  local platform_map = { 'ios', 'android', 'all' }
  local platform = platform_map[platform_choice]

  if not platform then
    return
  end

  -- Prompt for profile
  local profile_choice = vim.fn.confirm('Select profile:', '1 Staging\n2 Production', 1)
  local profile_map = { 'staging', 'production' }
  local profile = profile_map[profile_choice]

  if not profile then
    return
  end

  -- Build and execute the command
  local cmd = {
    'gh',
    'workflow',
    'run',
    'build_app_with_expo.yml',
    '--ref',
    branch,
    '--field',
    'platform=' .. platform,
    '--field',
    'profile=' .. profile,
    '--field',
    'should_submit=true',
    '--field',
    'disable_codepush=true',
  }

  print(string.format('Triggering Expo build: platform=%s, profile=%s, branch=%s', platform, profile, branch))

  local result = vim.fn.system(cmd)
  if vim.v.shell_error == 0 then
    vim.notify('Workflow triggered successfully 󰸞 ', vim.log.levels.INFO)
  else
    vim.notify('Failed to trigger workflow: ' .. result, vim.log.levels.ERROR)
  end
end

--- Toggles between component file and test file
--- If in component: opens test file (__tests__/file.spec.js, __test__/file.spec.js, or file.spec.js)
--- If in test: opens component file (.tsx, .ts, .jsx, .js)
function M.toggle_react_test_file()
  local filepath = get_absolute_path_current_buffer()
  local filename = filepath:match('([^/]+)$')
  local dir = filepath:match('(.*/)') or ''

  -- Check if current file is a test file
  local is_test_file = filename:match('%.spec%.') or filename:match('%.test%.')

  if is_test_file then
    -- If in a test file, find the component file
    local test_file_without_ext = filename:gsub('%.spec%..*$', ''):gsub('%.test%..*$', '')
    local parent_dir = dir:gsub('__tests?__/', '')

    -- Try original file extensions in order
    local original_file_extensions = { '.tsx', '.ts', '.jsx', '.js' }

    local original_file
    for _, ext in ipairs(original_file_extensions) do
      local location = parent_dir .. test_file_without_ext .. ext
      if vim.fn.filereadable(location) == 1 then
        original_file = location
        break
      end
    end

    if not original_file then
      vim.notify('Original file not found', vim.log.levels.WARN)
    else
      vim.cmd('edit ' .. original_file)
    end
  else
    -- If in a original file, find the test file
    local test_file_without_ext = filename:gsub('%.[^.]+$', '')

    -- Try test file locations and extensions in order
    local test_dirs = { '__tests__/', '__test__/', '' }
    local test_file_extensions = { '.spec.tsx', '.spec.ts', '.spec.jsx', '.spec.js' }
    local test_locations = {}

    local test_file
    for _, test_dir in ipairs(test_dirs) do
      for _, ext in ipairs(test_file_extensions) do
        local location = dir .. test_dir .. test_file_without_ext .. ext
        table.insert(test_locations, location)
        if vim.fn.filereadable(location) == 1 then
          test_file = location
          break
        end
      end
      if test_file then
        break
      end
    end

    if not test_file then
      vim.notify('Test file not found!', vim.log.levels.WARN)
    else
      vim.cmd('edit ' .. test_file)
    end
  end
end

--- Checkout current buffer from a specific branch
--- Useful for discarding local changes and getting a clean version from another branch
---@param branch string|nil Branch name (if nil, prompts user to select)
function M.checkout_from_branch(branch)
  local filepath = get_relative_path_current_buffer()

  if filepath == '' then
    vim.notify('No file in current buffer', vim.log.levels.WARN)
    return
  end

  -- If no branch provided, prompt user to select
  if not branch then
    local branches = { 'development', 'master', 'main' }
    vim.ui.select(branches, {
      prompt = 'Select branch to checkout from:',
    }, function(selected_branch)
      if not selected_branch then
        return
      end

      M.checkout_from_branch(selected_branch)
    end)
    return
  end

  local cmd = { 'git', 'checkout', branch, '--', filepath }
  local result = vim.fn.system(cmd)

  if vim.v.shell_error == 0 then
    vim.cmd('edit!') -- Reload buffer
  else
    vim.notify('Failed to checkout from ' .. branch .. ': ' .. result, vim.log.levels.ERROR)
  end
end

--- Get the default branch of the `origin` remote (e.g. 'master' or 'development')
---@return string|nil
local function get_default_origin_branch()
  local ref = vim.trim(vim.fn.system({ 'git', 'symbolic-ref', 'refs/remotes/origin/HEAD' }))

  if vim.v.shell_error == 0 and ref ~= '' then
    return ref:gsub('^refs/remotes/origin/', '')
  end

  -- Fallback: ask origin directly (works even if the local HEAD ref isn't set)
  local head_line = vim.fn.systemlist({ 'git', 'remote', 'show', 'origin' })
  for _, line in ipairs(head_line) do
    local branch = line:match('HEAD branch:%s*(%S+)')
    if branch then
      return branch
    end
  end

  return nil
end

--- Create and checkout a new branch based on the origin's default branch
--- Fetches the latest default branch from origin first, then branches off it
function M.create_branch_from_default()
  local default_branch = get_default_origin_branch()

  if not default_branch then
    vim.notify('Failed to determine default origin branch', vim.log.levels.ERROR)
    return
  end

  vim.ui.input({ prompt = string.format('New branch name (from origin/%s): ', default_branch) }, function(name)
    if not name or vim.trim(name) == '' then
      vim.notify('Cancelled 󰜺 ', vim.log.levels.INFO)
      return
    end

    name = vim.trim(name)

    vim.notify(string.format('Fetching origin/%s...', default_branch), vim.log.levels.INFO)
    vim.fn.system({ 'git', 'fetch', 'origin', default_branch })
    if vim.v.shell_error ~= 0 then
      vim.notify('Failed to fetch origin/' .. default_branch, vim.log.levels.ERROR)
      return
    end

    local result = vim.fn.system({ 'git', 'checkout', '-b', name, 'origin/' .. default_branch })
    if vim.v.shell_error == 0 then
      vim.notify(string.format('Created branch "%s" from origin/%s', name, default_branch), vim.log.levels.INFO)
    else
      vim.notify('Failed to create branch: ' .. result, vim.log.levels.ERROR)
    end
  end)
end

-- Check if the current working directory is `repo_name`, one of its git
-- worktrees (~/p/eh/worktree/<repo_name>/*), or one of its treehouse
-- worktrees (~/.treehouse/<repo_name>-<hash>/<id>/<repo_name>)
local function _is_repo(repo_name)
  local current_dir = vim.fn.getcwd()
  local repo_path = os.getenv('EH_REPOSITORY_DIR') .. '/' .. repo_name
  local worktree_base = os.getenv('EH_REPOSITORY_DIR') .. '/worktree/' .. repo_name .. '/'
  local treehouse_base = os.getenv('HOME') .. '/.treehouse/'

  if current_dir == repo_path or current_dir:find(worktree_base, 1, true) == 1 then
    return true
  end

  if current_dir:find(treehouse_base, 1, true) == 1 then
    local relative = current_dir:sub(#treehouse_base + 1)
    local repo_name_pattern = repo_name:gsub('%-', '%%-')
    return relative:match('^' .. repo_name_pattern .. '%-[^/]+/[^/]+/' .. repo_name_pattern .. '$') ~= nil
  end

  return false
end

-- Check if current working directory is the eh-mobile-pro repository
-- Returns true for:
--   - Main repo: ~/p/eh/eh-mobile-pro
--   - Any git worktree: ~/p/eh/worktree/eh-mobile-pro/*
--   - Any treehouse worktree: ~/.treehouse/eh-mobile-pro-<hash>/<id>/eh-mobile-pro
function M.is_mobile_repo()
  return _is_repo('eh-mobile-pro')
end

-- Check if current working directory is the frontend-core repository
-- Returns true for:
--   - Main repo: ~/p/eh/frontend-core
--   - Any git worktree: ~/p/eh/worktree/frontend-core/*
--   - Any treehouse worktree: ~/.treehouse/frontend-core-<hash>/<id>/frontend-core
function M.is_frontend_core_repo()
  return _is_repo('frontend-core')
end

--- Delete all listed buffers except the current one
--- Skips unsaved modified buffers instead of forcing their deletion
function M.delete_other_buffers()
  local current = vim.api.nvim_get_current_buf()
  local deleted = 0
  local skipped = 0

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local opts = vim.bo[buf]
    if buf ~= current and opts.buflisted then
      if opts.modified then
        skipped = skipped + 1
      else
        vim.api.nvim_buf_delete(buf, {})
        deleted = deleted + 1
      end
    end
  end

  local msg = string.format('Deleted %d buffer(s)', deleted)
  if skipped > 0 then
    msg = msg .. string.format(', skipped %d with unsaved changes', skipped)
  end
  vim.notify(msg, vim.log.levels.INFO)
end

function M.ToggleLineNumbers()
  if vim.wo.relativenumber then
    vim.wo.relativenumber = false
  else
    vim.wo.relativenumber = true
  end
end

function M.is_github_action_workflow()
  local filepath = vim.api.nvim_buf_get_name(0)
  local is_yml_yaml = filepath:match('%.ya?ml$')
  local in_workflows_dir = filepath:find('/.github/workflows/', 1, true) ~= nil

  -- render if current file is yml/yaml and in .github/workflows/ directory
  return is_yml_yaml and in_workflows_dir
end

function M.is_codecompanion()
  -- return package.loaded.codecompanion and vim.bo.filetype == 'codecompanion'
  return vim.bo.filetype == 'codecompanion'
end

return M
