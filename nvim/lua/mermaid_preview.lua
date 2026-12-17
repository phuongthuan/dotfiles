-- Preview the ```mermaid block under the cursor. The note file is never changed.
-- <leader>dm: render an SVG with mermaid-cli and open it in Chrome, where large diagrams can be zoomed.
-- <leader>da: draw the block as ASCII with mermaid-ascii in a float, for small diagrams.
-- Flowcharts laid out LR/RL are rendered as TD in both modes, because wide left-to-right layouts are too small.

local M = {}

local CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
local FLOWCHART_DIRECTION = 'TD'
local CACHE_DIR = vim.fn.stdpath('cache') .. '/mermaid'

-- Find a CLI on PATH, then in the places it is installed by Nix or go install.
-- Nvim started outside a login shell may not have these directories on PATH.
local function find_binary(name)
  local candidates = {
    vim.fn.exepath(name),
    vim.fn.expand('~/go/bin/' .. name),
    '/etc/profiles/per-user/' .. vim.env.USER .. '/bin/' .. name,
  }
  for _, candidate in ipairs(candidates) do
    if candidate ~= '' and vim.fn.executable(candidate) == 1 then
      return candidate
    end
  end
  return nil
end

-- Return the source of the ```mermaid block that contains the cursor line, or nil.
local function block_source_at_cursor()
  local bufnr = vim.api.nvim_get_current_buf()
  local line = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local open, body = nil, {}
  for i, text in ipairs(lines) do
    if not open and text:match('^%s*```mermaid%s*$') then
      open, body = i, {}
    elseif open and text:match('^%s*```%s*$') then
      if line >= open and line <= i then
        return table.concat(body, '\n')
      end
      open = nil
    elseif open then
      table.insert(body, text)
    end
  end
  return nil
end

local function preview_layout(source)
  local first, rest = source:match('^([^\n]*)(.*)$')
  local kind, direction = first:match('^%s*(%a+)%s+(%a%a)%s*$')
  if (kind == 'flowchart' or kind == 'graph') and (direction == 'LR' or direction == 'RL') then
    first = (first:gsub(direction .. '%s*$', FLOWCHART_DIRECTION))
  end
  return first .. rest
end

local function cache_path(source, ext)
  return CACHE_DIR .. '/' .. vim.fn.sha256(source) .. '.' .. ext
end

-- Render `source` to an SVG in the cache dir. Returns the SVG path, or nil and an error message.
local function render_svg(source)
  local mmdc = find_binary('mmdc')
  if not mmdc then
    return nil, 'mmdc not found. Install mermaid-cli (nix) and run nrs.'
  end
  if vim.fn.filereadable(CHROME) ~= 1 then
    return nil, 'Google Chrome not found at ' .. CHROME
  end

  local svg = cache_path(source, 'svg')
  if vim.uv.fs_stat(svg) then
    return svg
  end

  vim.fn.mkdir(CACHE_DIR, 'p')
  local mmd = cache_path(source, 'mmd')
  vim.fn.writefile(vim.split(source, '\n'), mmd)

  local result = vim
    .system({ mmdc, '-i', mmd, '-o', svg, '-b', 'white' }, {
      text = true,
      env = { PUPPETEER_EXECUTABLE_PATH = CHROME },
    })
    :wait()
  if result.code ~= 0 or not vim.uv.fs_stat(svg) then
    local message = vim.trim(result.stderr or '')
    return nil, message ~= '' and message or 'mmdc produced no output'
  end
  return svg
end

-- Draw `source` with mermaid-ascii. Returns the output lines, or nil and an error message.
local function render_ascii(source)
  local bin = find_binary('mermaid-ascii')
  if not bin then
    return nil, 'mermaid-ascii not found: go install github.com/AlexanderGrooff/mermaid-ascii@latest'
  end

  local result = vim.system({ bin, '--file', '-' }, { stdin = source, text = true }):wait()
  if result.code ~= 0 then
    return nil, vim.trim(result.stderr or 'mermaid-ascii failed')
  end
  return vim.split(result.stdout, '\n', { trimempty = true })
end

local function show_float(lines)
  local width = 0
  for _, text in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(text))
  end
  width = math.min(width + 2, vim.o.columns - 4)
  local height = math.min(#lines, vim.o.lines - 6)

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = 'wipe'

  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = 'minimal',
    border = 'rounded',
    title = ' mermaid-ascii (q to close) ',
    title_pos = 'center',
  })
  vim.wo[win].wrap = false

  for _, lhs in ipairs({ 'q', '<Esc>' }) do
    vim.keymap.set('n', lhs, function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
    end, { buffer = buf, nowait = true, silent = true })
  end
end

local function current_source()
  local source = block_source_at_cursor()
  if not source then
    vim.notify('No ```mermaid block under the cursor', vim.log.levels.WARN)
    return nil
  end
  return preview_layout(source)
end

function M.browser_at_cursor()
  local source = current_source()
  if not source then
    return
  end
  local svg, err = render_svg(source)
  if not svg then
    vim.notify('mermaid render failed: ' .. err, vim.log.levels.ERROR)
    return
  end
  vim.system({ 'open', '-a', 'Google Chrome', svg })
  vim.notify('Opened ' .. svg .. ' in Chrome')
end

function M.ascii_at_cursor()
  local source = current_source()
  if not source then
    return
  end
  local lines, err = render_ascii(source)
  if not lines then
    vim.notify('mermaid-ascii failed: ' .. err, vim.log.levels.ERROR)
    return
  end
  show_float(lines)
end

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  callback = function(args)
    vim.keymap.set('n', '<leader>dm', M.browser_at_cursor, {
      buffer = args.buf,
      silent = true,
      desc = 'Mermaid: preview block in Chrome (zoomable)',
    })
    vim.keymap.set('n', '<leader>da', M.ascii_at_cursor, {
      buffer = args.buf,
      silent = true,
      desc = 'Mermaid: preview block as ASCII',
    })
  end,
})

return M
