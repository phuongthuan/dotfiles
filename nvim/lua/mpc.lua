-- Music Player Client (MPC) configuration
-- Commands and keymaps for controlling music via SSH

local command = vim.api.nvim_create_user_command

-- =============================================================================
-- Commands
-- =============================================================================

command('PlaySong', function(opts)
  local song_name = opts.args ~= '' and opts.args or vim.fn.input('  Song name: ')
  if song_name == '' then
    vim.notify('Cancelled', vim.log.levels.INFO)
    return
  end
  -- Force login shell to load zshrc and media.zsh
  local cmd = 'ssh mac-mini \'zsh -i -l -c "pls ' .. vim.fn.shellescape(song_name) .. '" 2>/dev/null\''
  local result = vim.fn.system(cmd)

  if vim.v.shell_error == 0 then
    vim.notify('Playing: ' .. song_name, vim.log.levels.INFO)
  else
    vim.notify('Error: ' .. result, vim.log.levels.ERROR)
  end
end, { nargs = '*', desc = 'Play Song' })

command('MpcNext', function()
  local result = vim.fn.system('ssh mac-mini "mpc next" 2>/dev/null')
  if vim.v.shell_error == 0 then
    vim.notify(result, vim.log.levels.INFO)
  else
    vim.notify('Error: ' .. result, vim.log.levels.ERROR)
  end
end, { desc = 'Play Next Song' })

command('MpcPrev', function()
  local result = vim.fn.system('ssh mac-mini "mpc prev" 2>/dev/null')
  if vim.v.shell_error == 0 then
    vim.notify(result, vim.log.levels.INFO)
  else
    vim.notify('Error: ' .. result, vim.log.levels.ERROR)
  end
end, { desc = 'Play Previous Song' })

command('MpcToggle', function()
  vim.fn.system('ssh mac-mini "mpc toggle" 2>/dev/null')
  vim.notify(' Music: Toggled ', vim.log.levels.INFO)
end, { desc = 'Toggle Play/Pause' })

command('MpcStatus', function()
  local result = vim.fn.system('ssh mac-mini "mpc status" 2>/dev/null')
  if vim.v.shell_error == 0 then
    vim.notify(result, vim.log.levels.INFO)
  else
    vim.notify('Error: ' .. result, vim.log.levels.ERROR)
  end
end, { desc = 'Show Music Status' })

-- =============================================================================
-- Keymaps
-- =============================================================================

local utils = require('utils')
local nmap = utils.nmap

nmap('<leader>mt', '<cmd>MpcToggle<cr>', { desc = 'MPC Pause/Play' })
nmap('<leader>mn', '<cmd>MpcNext<cr>', { desc = 'MPC Next' })
nmap('<leader>m?', '<cmd>MpcStatus<cr>', { desc = 'MPC Status' })
