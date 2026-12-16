---@brief
---
--- https://github.com/oxalica/nil
---
--- Language server for Nix. Installed by Nix (`nil` in `nix/common/home.nix`), not by Mason.
--- Formatting uses `nixfmt`, which is installed by the same Nix config.

---@type vim.lsp.Config
return {
  cmd = { 'nil' },
  filetypes = { 'nix' },
  root_markers = { 'flake.nix', '.git' },
  settings = {
    ['nil'] = {
      formatting = { command = { 'nixfmt' } },
    },
  },
}
