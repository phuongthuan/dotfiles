# AGENTS.md

This file provides guidance to AI coding agents (Claude Code, GitHub Copilot,
etc.) when working with code in this repository. `CLAUDE.md` and
`.github/copilot-instructions.md` are symlinks to this file — edit this file
only; the others will always stay in sync.

## Overview

Personal dotfiles for macOS development environment. No traditional build/test
process — this repo is managed via symlinks to `~/.config/` directories.

**Target OS:** macOS (Darwin) | **Package Manager:** Nix (nix-darwin + home-manager, see `nix/README.md`) | **Font:**
VictorMono Nerd Font | **Theme:** Gruvbox Dark (consistent across all tools)

## Tool Stack

| Category        | Tools                                                       |
| --------------- | ----------------------------------------------------------- |
| Editor          | Neovim (Lua, `vim.pack` — Neovim's built-in plugin manager) |
| Terminal        | Ghostty (primary), Alacritty, Kitty, WezTerm                |
| Multiplexer     | herdr (terminal multiplexer for coding agents)              |
| Shell           | Zsh + oh-my-zsh + Starship prompt                           |
| Window Manager  | AeroSpace (i3-like tiling for macOS)                        |
| Package Manager | Nix (nix-darwin + home-manager, flake in `nix/`)            |
| Version Manager | mise — Node.js 20.19.4, Ruby 3.1.4, Lua 5.1                 |

## Commands

```bash
# Format Lua files
stylua nvim

# Check Lua formatting without writing
stylua --check nvim

# Apply the Nix configuration (nix/README.md)
sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp

# Source zsh config
source ~/.dotfiles/zsh/zshrc

# List installed tool versions
mise ls

# Install tools from config
mise install
```

## Scripts in bin/

Every executable in `bin/` is linked into `~/.local/bin` by Nix, so never create that symlink by hand.
When you add a script to `bin/`, add its file name to `binScripts` in `nix/darwin/home.nix`.
Nix cannot read the `bin/` directory in pure evaluation, so the list has to be edited by hand.
After the edit, the user runs `sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp`.
If a manual symlink with the same name already exists in `~/.local/bin`, the switch fails, so remove it first.

## Worktrees (treehouse)

Repos may be checked out as `treehouse` worktrees, not just plain git worktrees.
Treehouse worktree paths follow this convention:

```
~/.treehouse/<repo-name>-<hash>/<worktree-id>/<repo-name>
```

e.g. `~/.treehouse/eh-mobile-pro-3958c1/2/eh-mobile-pro`. The `<hash>` and
`<worktree-id>` segments are opaque and vary per checkout, so repo-detection
helpers must match on the pattern rather than an exact path — see
`_is_mobile_repo`/`_is_frontend_core_repo` in `nvim/plugin/picker.lua`.

## Neovim Version Management (Nix)

Neovim comes from nixpkgs (`neovim` in `nix/common/home.nix`), so its version is locked in `nix/flake.lock`.
The config in `nvim/` is linked into `~/.config/nvim` and is not tied to the version.

**Upgrading Neovim:** nixpkgs updates every package together, so Neovim moves only when nixpkgs is updated.

```bash
cd ~/p/dotfiles/nix
nix flake update nixpkgs
sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp
```

Commit `nix/flake.lock` after the switch. Check the version with `nvim --version`.

## Neovim Architecture

Config: `nvim/` (uses `vim.pack`, Neovim's built-in plugin manager).

**Load order:** `init.lua` → `config` → `packer` → `keymaps` → `autocmds` →
`commands` → `functions` → `gh-cli` → `mpc`

```
nvim/
├── init.lua                  # Entry point; sets mapleader = ' ', global table _G.t
├── lua/
│   ├── config.lua            # All vim options and globals
│   ├── keymaps.lua           # Global keymaps
│   ├── autocmds.lua          # Autocommands
│   ├── commands.lua          # Custom Ex commands
│   ├── functions.lua         # Shared Lua functions
│   ├── gh-cli.lua            # GitHub CLI integration
│   ├── mpc.lua               # Music player client commands and keymaps (MPD over SSH)
│   ├── packer.lua            # vim.pack setup + PackUpdate/PackStatus/PackDelete commands
│   ├── utils.lua             # Shared module: mapper_factory, env vars, icons, colors
│   └── overseer/template/    # Overseer task templates (yarn, mobile, maestro, etc.)
├── plugin/                   # Plugin configs, each file is a domain
│   ├── lsp.lua               # LSP + mason.nvim setup
│   ├── completion.lua        # Completion engine (blink.cmp)
│   ├── treesitter.lua        # Treesitter
│   ├── picker.lua            # File/symbol picker (MiniPick)
│   ├── git.lua               # Git integration
│   ├── clue.lua              # Keymap hints (mini.clue)
│   ├── coding.lua            # Editing utilities (pairs, jump, ai, autotag)
│   ├── editor.lua            # Editing tools (oil, surround, spectre, visual-multi, toggleterm)
│   ├── format.lua            # Formatting
│   ├── harpoon.lua           # Harpoon file marks
│   ├── heirline.lua          # Status line
│   ├── ui.lua                # UI plugins
│   ├── colorscheme.lua       # Colorscheme
│   └── folding.lua           # Folding
├── lsp/                      # Per-language LSP configs (loaded by plugin/lsp.lua)
│   └── *.lua                 # basedpyright, bashls, lua_ls, nil_ls, ruby_lsp, ts_ls, yamlls
├── extras/                   # Optional plugins (e.g. ai.lua for copilot/codecompanion)
└── .stylua.toml               # Formatter: 120 cols, 2-space indent, single quotes
```

### Keymap convention

`utils.lua` exports pre-built mode mappers — use these instead of calling
`vim.keymap.set` directly:

```lua
local utils = require('utils')
local nmap = utils.nmap
local vmap = utils.vmap
local imap = utils.imap

nmap('<leader>ff', '<cmd>lua MiniPick.builtin.files()<cr>', { desc = 'Find files' })

-- Or use the factory for other modes:
local xmap = utils.mapper('x')
```

### Plugin convention

Each `plugin/*.lua` file calls `vim.pack.add({...})` at the top, then configures
the plugins inline. No return value needed.

```lua
vim.pack.add({
  'https://github.com/author/plugin-name',
})

-- configure inline below
```

Pin a version when needed:

```lua
vim.pack.add({
  { src = 'https://github.com/author/plugin-name', version = vim.version.range('^1') },
})
```

For optional plugins, add to `extras/` and `vim.pack.add` there.

### Plugin documentation

Installed `vim.pack` plugins live at
`~/.local/share/nvim/site/pack/core/opt/<plugin-name>/`. Read their docs
before answering questions about a specific plugin's config or API instead of
relying on training data, which may be stale. Run
`ls <plugin-dir>` and `ls <plugin-dir>/doc` first — layout varies by plugin,
falling into three patterns:

- **Vim-help only** (most plugins: mini.\*, gitsigns.nvim, neogit,
  nvim-treesitter, mason.nvim, ...): a single `doc/<name>.txt`. Read directly
  as plain text, or use `:help <topic>` inside Neovim. If it reports "No help
  for...", generate tags first:
  `:helptags ~/.local/share/nvim/site/pack/core/opt/<plugin-name>/doc`
- **Vim-help + supplementary Markdown** (oil.nvim, conform.nvim,
  overseer.nvim, blink.cmp, codecompanion.nvim, kulala.nvim, render-markdown.nvim):
  `doc/<name>.txt` is the entry point/reference; extra `doc/*.md` files
  (`recipes.md`, `api.md`, `guides.md`, etc.) cover deep-dive topics — check
  both.
- **Markdown only, no `doc/` dir** (heirline.nvim, harpoon, image.nvim,
  nvim-ts-autotag, xls-viewer.nvim): read `README.md`
  at the plugin root, plus any other `.md` files present (e.g. heirline.nvim's
  `cookbook.md`).

### Neovim conventions

- No line numbers (`vim.o.number = false`) — intentional
- No Python/Perl providers — disabled intentionally
- Use `vim.o`/`vim.opt` for options, `vim.api.nvim_create_autocmd` for autocmds
- `require('utils')` is the single shared module (env, icons, colors, mappers)
- Global table `_G.t = {}` available for shared state
  (`t.home = os.getenv('HOME')`)
- Autocmd groups go through the `augroup(name)` helper in `autocmds.lua`, which
  prefixes every group with `user` (e.g. `userhighlight_yanked_text`)
- Cursor stays centered after `n`/`N` search jumps (`nzzzv`/`Nzzzv`)
- `.env` / `.env.*` files are auto-detected as filetype `sh`

## Code Style

- **Lua:** 2-space indent, 120-col width, single quotes, always use parentheses
  — enforced by StyLua
- **Shell/TOML/YAML:** 2-space indent; no tabs anywhere
- **Paths:** always use `$HOME` or `~`, never hardcode absolute paths
- **Naming:** module tables as `M`, mode mappers as `nmap`/`vmap`/`imap`,
  constants as `UPPER_SNAKE_CASE`, private functions prefixed with `_`

## Gruvbox Colors

Use these across all configs (Ghostty, herdr, Neovim, etc.):

```
hard-black: #282828   black:      #3c3836   white:   #fbf1c7
gray:       #a89984   orange:     #fe8019   purple:  #d3869b
blue:       #458588   light-blue: #83a598   green:   #b8bb26
aqua:       #8ec07c   red:        #cc241d   yellow:  #fabd2f
```

## Reference Files

- LSP configs: `nvim/lsp/*.lua` (basedpyright, bashls, lua_ls, nil_ls, ruby_lsp, ts_ls,
  yamlls)
- Snippets (VS Code format): `snippets/` — lua, typescript, shell, html, json,
  markdown, package
