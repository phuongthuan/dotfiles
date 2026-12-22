vim.pack.add({
  'https://github.com/rebelot/heirline.nvim',
})

local f = require('functions')
local utils = require('heirline.utils')
local conditions = require('heirline.conditions')

local env = require('utils').env
local icons = require('utils').icons
local colors = require('utils').colors.gruvbox_dark

local function format_directory(path)
  if not path or path == '' then
    return ''
  end
  local home = os.getenv('HOME')
  if path:sub(1, #home) == home then
    return '~' .. path:sub(#home + 1)
  end
  return path
end

local function GetFileIcons()
  local filename = vim.api.nvim_buf_get_name(0)
  local extension = vim.fn.fnamemodify(filename, ':e')
  return require('nvim-web-devicons').get_icon_color(filename, extension, { default = true })
end

local function disabled_filetypes(self)
  return not conditions.buffer_matches({
    filetype = self.filetypes,
  }) and not f.is_codecompanion()
end

---Winbar configuration for heirline.nvim
---@return table
local function winbar()
  local VimLogo = { provider = ' ', hl = 'VimLogo' }

  local GitHubActionWorkflowIcon = {
    condition = f.is_github_action_workflow(),
    provider = function()
      return ' '
    end,
    hl = { fg = colors.purple, bold = true },
    on_click = {
      callback = function()
        local repo = 'eh-mobile-pro'
        local user = env.GITHUB_USERNAME
        local workflow = vim.fn.expand('%:t')

        -- Build the URL (no workflow specified)
        local url =
          string.format('https://github.com/Thinkei/%s/actions/workflows/%s?query=actor%%3A%s', repo, workflow, user)

        vim.fn.system({ 'open', url })

        vim.notify('📦 Opening GitHub Actions: ' .. url, vim.log.levels.INFO)
      end,
      name = 'wb_gha_workflow_click',
    },
  }

  local FileIcon = {
    init = function(self)
      self.icon, self.icon_color = GetFileIcons()
    end,
    provider = function(self)
      return self.icon and (self.icon .. ' ') or ''
    end,
    hl = function(self)
      return { fg = self.icon_color }
    end,
  }

  local FileType = {
    condition = function()
      return vim.bo.filetype ~= ''
    end,
    init = function(self)
      self.is_gha_workflow = f.is_github_action_workflow()
      self.icon, self.icon_color = GetFileIcons()
    end,
    provider = function(self)
      if self.is_gha_workflow then
        return GitHubActionWorkflowIcon.provider()
      else
        return FileIcon.provider(self)
      end
    end,
    hl = function(self)
      if self.is_gha_workflow then
        return GitHubActionWorkflowIcon.hl
      else
        return FileIcon.hl(self)
      end
    end,
    on_click = {
      callback = function(self)
        if self.is_gha_workflow then
          GitHubActionWorkflowIcon.on_click.callback()
        end
      end,
      name = 'wb_filetype_click',
    },
  }

  local Directory = {
    {
      provider = function()
        local path
        local bufname = vim.api.nvim_buf_get_name(0)

        if package.loaded.oil then
          path = require('oil').get_current_dir()
        end

        if not path or path == '' then
          if bufname ~= '' then
            path = vim.fn.fnamemodify(bufname, ':h')
          else
            return ''
          end
        end

        if path == '' or path == '.' then
          return ''
        end

        path = format_directory(path)

        if #path > 0 and not conditions.width_percent_below(#path, 0.85) then
          path = vim.fn.pathshorten(path)
        end

        return path
      end,
      hl = { fg = colors.gray },
      on_click = {
        callback = function()
          local path
          local bufname = vim.api.nvim_buf_get_name(0)

          if package.loaded.oil then
            path = require('oil').get_current_dir()
          end

          if not path or path == '' then
            if bufname ~= '' then
              path = vim.fn.fnamemodify(bufname, ':h')
            end
          end

          if not path or path == '' or path == '.' then
            return
          end

          -- Ensure trailing slash
          if path:sub(-1) ~= '/' then
            path = path .. '/'
          end

          vim.fn.setreg('+', path)
          vim.notify('📋 Copied: ' .. path, vim.log.levels.INFO)
        end,
        name = 'wb_directory_click',
      },
    },
    {
      condition = function()
        local bufname = vim.api.nvim_buf_get_name(0)
        if bufname == '' then
          return false
        end
        local path = vim.fn.fnamemodify(bufname, ':h')
        return path ~= '' and path ~= '.'
      end,
      provider = '/',
      hl = { fg = colors.gray },
    },
  }

  local FileName = {
    provider = function()
      local filename

      if package.loaded.oil then
        filename = require('oil').get_current_dir()
      end

      if not filename then
        filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':t')
      end

      if filename == '' then
        return '[No Name]'
      end

      return filename
    end,
    hl = function()
      if vim.bo.modified then
        return { fg = colors.aqua, bold = true, force = true }
      else
        return { fg = colors.bright_fg }
      end
    end,
  }

  local FileFlags = {
    {
      condition = function()
        return vim.bo.modified
      end,
      provider = ' ',
      hl = { fg = colors.red },
    },
    {
      condition = function()
        return not vim.bo.modifiable or vim.bo.readonly
      end,
      provider = ' ',
      hl = { fg = colors.orange },
    },
  }

  local FileSize = {
    provider = function()
      -- stackoverflow, compute human readable file size
      local suffix = { 'b', 'k', 'M', 'G', 'T', 'P', 'E' }
      local fsize = vim.fn.getfsize(vim.api.nvim_buf_get_name(0))
      fsize = (fsize < 0 and 0) or fsize
      if fsize < 1024 then
        return ' [~' .. fsize .. suffix[1] .. '] '
      end
      local i = math.floor((math.log(fsize) / math.log(1024)))
      return ' [~' .. string.format('%.2g%s', fsize / math.pow(1024, i), suffix[i + 1]) .. '] '
    end,
    hl = { fg = colors.purple },
  }

  return {
    FileType,
    Directory,
    FileName,
    FileSize,
    FileFlags,
    { provider = '%=' },
    VimLogo,
  }
end

---Statusline configuration for heirline.nvim
---@return table
local function statusline()
  local Spacer = { provider = ' ' }

  local ViMode = {
    static = {
      mode_names = {
        n = '',
        no = '?',
        nov = '?',
        noV = '?',
        ['no\22'] = '?',
        niI = 'i',
        niR = 'r',
        niV = 'v',
        nt = 't',
        v = '',
        vs = '',
        V = '',
        Vs = '',
        ['\22'] = '^V',
        ['\22s'] = '^V',
        s = 'S',
        S = 'S_',
        ['\19'] = '^S',
        i = 'I',
        ic = 'Ic',
        ix = 'Ix',
        R = 'R',
        Rc = 'Rc',
        Rx = 'Rx',
        Rv = 'Rv',
        Rvc = 'Rv',
        Rvx = 'Rv',
        c = 'C',
        cv = 'Ex',
        r = '...',
        rm = 'M',
        ['r?'] = '?',
        ['!'] = '!',
        t = '  ',
      },
      mode_colors = {
        n = colors.aqua,
        i = colors.green,
        v = colors.purple,
        V = colors.purple,
        ['\22'] = colors.purple,
        c = colors.orange,
        s = colors.purple,
        S = colors.purple,
        ['\19'] = colors.purple,
        R = colors.red,
        r = colors.red,
        ['!'] = colors.red,
        t = colors.dark_red,
      },
    },
    init = function(self)
      self.mode = vim.fn.mode(1)
    end,
    provider = function(self)
      return '%2(' .. (self.mode_names[self.mode] or self.mode) .. '%) '
    end,
    hl = function(self)
      local mode = self.mode
      return {
        bg = self.mode_colors[mode],
        fg = colors.black,
        bold = true,
      }
    end,
    update = {
      'ModeChanged',
      pattern = '*:*',
      callback = vim.schedule_wrap(function()
        vim.cmd('redrawstatus')
      end),
    },
  }

  local GitIcon = {
    provider = function()
      return '  '
    end,
    hl = { fg = colors.purple },
    on_click = {
      callback = function(self)
        local branch = self.status_dict.head
        if branch then
          vim.fn.setreg('+', branch)
          vim.notify('Copied branch  "' .. branch .. '" to clipboard ✔', vim.log.levels.INFO)
        else
          vim.notify('Could not determine branch name', vim.log.levels.WARN)
        end
      end,
      name = 'sl_git_branch_icon_click',
    },
  }

  local GitHubActionsIcon = {
    condition = function(self)
      return conditions.is_git_repo() and not conditions.buffer_matches({
        filetype = self.filetypes,
      })
    end,
    provider = function()
      return '  '
    end,
    hl = { fg = colors.bright_fg, bold = true },
    on_click = {
      callback = utils.open_github_workflow,
      name = 'sl_gha_click',
    },
  }

  local Git = {
    condition = function(self)
      return conditions.is_git_repo() and not conditions.buffer_matches({
        filetype = self.filetypes,
      })
    end,
    init = function(self)
      self.status_dict = vim.b.gitsigns_status_dict or {}
      self.added_count = self.status_dict.added or 0
      self.removed_count = self.status_dict.removed or 0
      self.changed_count = self.status_dict.changed or 0
    end,
    hl = { fg = colors.orange },
    GitIcon,
    {
      provider = function(self)
        return self.status_dict.head or ''
      end,
      on_click = {
        callback = function(self)
          -- Get PR URL using gh CLI
          local branch = self.status_dict.head
          local pr_url_id = vim.trim(vim.fn.system({ 'gh', 'pr', 'view', branch, '--json', 'url', '--jq', '.url' }))

          if pr_url_id ~= '' then
            vim.fn.system({ 'open', pr_url_id })
            vim.notify(' Opening PR: ' .. pr_url_id, vim.log.levels.INFO)
          else
            vim.notify('No PR found !', vim.log.levels.WARN)
          end
        end,
        name = 'sl_git_branch_name_click',
      },
    },
    {
      condition = function(self)
        return self.added_count > 0 or self.removed_count > 0 or self.changed_count > 0
      end,
      provider = '(',
    },
    {
      provider = function(self)
        local count = self.added_count
        return count > 0 and ('+' .. count) or ''
      end,
      hl = { fg = colors.green },
    },
    {
      provider = function(self)
        local count = self.removed_count
        return count > 0 and ('-' .. count) or ''
      end,
      hl = { fg = colors.red },
    },
    {
      provider = function(self)
        local count = self.changed_count
        return count > 0 and ('~' .. count) or ''
      end,
      hl = { fg = colors.yellow },
    },
    {
      condition = function(self)
        return self.added_count > 0 or self.removed_count > 0 or self.changed_count > 0
      end,
      provider = ')',
    },
  }

  local Diagnostics = {
    condition = conditions.has_diagnostics,
    static = {
      error_icon = icons.diagnostics.error,
      warn_icon = icons.diagnostics.warn,
      info_icon = icons.diagnostics.info,
      hint_icon = icons.diagnostics.hint,
    },
    init = function(self)
      self.errors = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
      self.warnings = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.WARN })
      self.infos = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.INFO })
      self.hints = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.HINT })
    end,
    Spacer,
    {
      condition = function(self)
        return self.errors > 0
      end,
      provider = function(self)
        return self.error_icon .. self.errors .. ' '
      end,
      hl = { fg = colors.red },
    },
    {
      condition = function(self)
        return self.warnings > 0
      end,
      provider = function(self)
        return self.warn_icon .. self.warnings .. ' '
      end,
      hl = { fg = colors.yellow },
    },
    {
      condition = function(self)
        return self.infos > 0
      end,
      provider = function(self)
        return self.info_icon .. self.infos .. ' '
      end,
      hl = { fg = colors.light_blue },
    },
    {
      condition = function(self)
        return self.hints > 0
      end,
      provider = function(self)
        return self.hint_icon .. self.hints .. ' '
      end,
      hl = { fg = colors.aqua },
    },
  }

  local FileName = {
    condition = disabled_filetypes,
    provider = function()
      local filename = vim.fn.expand('%:t')

      if filename == '' then
        return '[No Name]'
      end

      return ' ' .. filename .. ' '
    end,
    hl = { fg = colors.bright_fg, bold = true },
    on_click = {
      callback = function()
        require('aerial').toggle()
      end,
      name = 'wb_filename_click',
    },
  }

  local Filepath = {
    condition = disabled_filetypes,
    provider = function()
      local filename

      if package.loaded.oil then
        filename = require('oil').get_current_dir()
      end

      if not filename then
        filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':.')
      end

      if filename == '' then
        return '[No Name]'
      end

      if not conditions.width_percent_below(#filename, 0.90) then
        filename = vim.fn.pathshorten(filename)
      end

      return ' ' .. filename .. ' '
    end,
    hl = { fg = colors.bright_fg, bold = true },
    on_click = {
      callback = function()
        require('aerial').toggle()
      end,
      name = 'wb_filename_click',
    },
  }

  local FileIcon = {
    condition = function()
      return vim.bo.filetype ~= ''
    end,
    init = function(self)
      local filename = self.filename
      local extension = vim.fn.fnamemodify(filename, ':e')
      self.icon, self.icon_color = require('nvim-web-devicons').get_icon_color(filename, extension, { default = true })
    end,
    provider = function(self)
      return self.icon and (' ' .. self.icon) or ''
    end,
    hl = function(self)
      return { fg = self.icon_color }
    end,
  }

  local FileType = {
    provider = function()
      return ' ' .. vim.bo.filetype .. ' '
    end,
    hl = { fg = colors.purple },
  }

  local FileEncoding = {
    provider = function()
      local enc = (vim.bo.fenc ~= '' and vim.bo.fenc) or vim.o.enc
      return enc ~= 'utf-8' and enc:upper() or ''
    end,
    hl = { fg = colors.gray },
  }

  local LSP = {
    condition = conditions.lsp_attached,
    update = { 'LspAttach', 'LspDetach' },
    provider = function()
      local names = {}
      for i, server in pairs(vim.lsp.get_clients({ bufnr = 0 })) do
        table.insert(names, server.name)
      end
      -- return ' 󰿘 [' .. table.concat(names, ' ') .. ']'
      return '  [' .. table.concat(names, ' ') .. ']'
    end,
    hl = { fg = colors.yellow, bold = true },
    on_click = {
      callback = function()
        vim.defer_fn(function()
          vim.cmd('LspInfo')
        end, 100)
      end,
      name = 'sl_lsp_click',
    },
  }

  local ScrollBar = {
    static = {
      -- sbar = { '▁', '▂', '▃', '▄', '▅', '▆', '▇', '█' },
      sbar = { '🭶', '🭷', '🭸', '🭹', '🭺', '🭻' },
    },
    condition = disabled_filetypes,
    provider = function(self)
      local curr_line = vim.api.nvim_win_get_cursor(0)[1]
      local lines = vim.api.nvim_buf_line_count(0)
      local i = math.floor((curr_line - 1) / lines * #self.sbar) + 1
      return string.rep(self.sbar[i], 2)
    end,
    hl = { fg = colors.purple },
  }

  local Mtime = {
    condition = function()
      return vim.bo.buftype == '' and vim.api.nvim_buf_get_name(0) ~= ''
    end,
    update = { 'BufEnter', 'BufWritePost', 'FileChangedShellPost' },
    provider = function()
      local mtime = vim.fn.getftime(vim.api.nvim_buf_get_name(0))
      if mtime < 0 then
        return ''
      end
      return vim.fn.strftime('%Y-%m-%d %H:%M', mtime) .. ' '
    end,
    hl = { fg = colors.gray },
  }

  local Ruler = {
    condition = function(self)
      return not conditions.buffer_matches({
        filetype = self.filetypes,
      })
    end,
    {
      provider = '',
      hl = { fg = colors.bright_fg },
    },
    {
      -- %L = number of lines in the buffer
      -- %P = percentage through file of displayed window
      provider = ' %P% /%2L ',
      hl = {
        fg = colors.bright_bg,
        bg = colors.bright_fg,
      },
      on_click = {
        callback = function()
          local line = vim.api.nvim_win_get_cursor(0)[1]
          local total_lines = vim.api.nvim_buf_line_count(0)

          if math.floor((line / total_lines)) > 0.5 then
            vim.cmd('normal! gg')
          else
            vim.cmd('normal! G')
          end
        end,
        name = 'sl_ruler_click',
      },
    },
  }

  -- Overseer
  local function rpad(child)
    return {
      condition = child.condition,
      child,
      Spacer,
    }
  end

  local function OverseerTasksForStatus(status)
    return {
      condition = function(self)
        return self.tasks[status]
      end,
      provider = function(self)
        return string.format('%s%d', self.symbols[status], #self.tasks[status])
      end,
      hl = function()
        return {
          fg = utils.get_highlight(string.format('Overseer%s', status)).fg,
        }
      end,
    }
  end

  local OverseerTaskName = {
    condition = function(self)
      return self.running_task ~= nil
    end,
    provider = function(self)
      local name = self.running_task.name or 'Task'
      -- Truncate long names to 30 chars
      if #name > 30 then
        name = name:sub(1, 27) .. '…'
      end
      return string.format('󰑮 %s', name)
    end,
    hl = function()
      return {
        fg = utils.get_highlight('OverseerRUNNING').fg,
        bold = true,
      }
    end,
  }

  local Overseer = {
    condition = function()
      return package.loaded.overseer
    end,
    init = function(self)
      local tasks = require('overseer.task_list').list_tasks({ unique = true, include_ephemeral = true })
      local tasks_by_status = require('overseer.util').tbl_group_by(tasks, 'status')
      self.tasks = tasks_by_status

      -- Get the most recently started running task
      if tasks_by_status['RUNNING'] and #tasks_by_status['RUNNING'] > 0 then
        local running_tasks = tasks_by_status['RUNNING']
        table.sort(running_tasks, function(a, b)
          return (a.time_start or 0) > (b.time_start or 0)
        end)
        self.running_task = running_tasks[1]
      else
        self.running_task = nil
      end
    end,
    static = {
      symbols = {
        ['CANCELED'] = ' 󰜺 ',
        ['FAILURE'] = '  ',
        ['SUCCESS'] = ' 󰄴 ',
        ['RUNNING'] = ' 󰑮 ',
      },
    },

    OverseerTaskName,
    Spacer,
    rpad(OverseerTasksForStatus('CANCELED')),
    -- rpad(OverseerTasksForStatus('RUNNING')),
    rpad(OverseerTasksForStatus('SUCCESS')),
    rpad(OverseerTasksForStatus('FAILURE')),
  }

  return {
    static = {
      filetypes = {
        '^git.*',
        '^minifiles$',
        '^toggleterm$',
        '^Neogit',
        'OverseerOutput',
        '^health',
        'oil',
      },
      force_inactive_filetypes = {
        '^netrw$',
      },
    },
    condition = function(self)
      return not conditions.buffer_matches({
        filetype = self.force_inactive_filetypes,
      })
    end,
    {
      ViMode,
      -- ScrollBar,
      Git,
      GitHubActionsIcon,
      FileName,
      Diagnostics,
      Overseer,
      -- CodeCompanionChatBuffer,
      { provider = '%=' },
      LSP,
      FileType,
      Mtime,
      Ruler,
    },
  }
end

require('heirline').setup({
  winbar = winbar(),
  statusline = statusline(),
  colors = colors,
  opts = {
    disable_winbar_cb = function(args)
      return conditions.buffer_matches({
        buftype = { 'nofile', 'prompt', 'help', 'quickfix', 'terminal' },
        filetype = { '^git.*', 'lspinfo', 'minifiles', 'codecompanion', 'toggleterm' },
      }, args.buf)
    end,
  },
})
