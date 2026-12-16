# Updating Nix packages

Run these steps every few months, or when a package is needed in a newer version.
All commands run from `~/p/dotfiles/nix` unless noted.
`sudo` commands must be run in a terminal you control, because they prompt for a password.

## 1. Record the current state

Start from an up-to-date branch and keep a copy of the current lock file.

```
cd ~/p/dotfiles && git pull --ff-only
cp nix/flake.lock /private/tmp/flake.lock.before
```

## 2. Update the lock file

Update every input:

```
nix flake update
```

Or update one input only, which is easier to review:

```
nix flake update nixpkgs
```

Updating `nixpkgs` brings in a newer package set.
Updating `nix-darwin` or `home-manager` changes how the configuration is applied, so read their release notes first.

## 3. Build without switching

```
darwin-rebuild build --flake ~/p/dotfiles/nix#mbp
nix store diff-closures /run/current-system ./result
```

`diff-closures` lists every package whose version changes.
The build does not change the running system.
If the build fails, fix the configuration or revert the lock file before continuing.

## 4. Check the packages that break most often

- Neovim: the config uses `vim.pack`, which needs Neovim 0.12 or newer.
- tree-sitter CLI: `nvim-treesitter` (main branch) needs version 0.26.1 or newer.
- Language servers: `lua-language-server`, `typescript-language-server`, `ruby-lsp`, `bash-language-server`, `yaml-language-server`, `basedpyright`.
- Espanso and AeroSpace: macOS may ask for Accessibility permission again after an update.
- Simulator and Xcode: the local iOS workflow depends on the Xcode version selected with `xcode-select`.

## 5. Switch

```
sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp
```

## 6. Verify

```
rtk --version
nvim --version
tree-sitter --version
espanso status
```

Open a new terminal to confirm the shell still loads.
In Neovim, open a TypeScript file and a Lua file to confirm the language servers attach.
Type `:test` in a text field to confirm Espanso still expands.

## 7. Commit the lock file

Commit only after the verification passes.

```
git add nix/flake.lock
git commit -m "nix: update flake inputs"
git push origin nix-darwin-setup
```

If the update also needed configuration changes, commit those separately.

## If something breaks

Roll back to the previous generation:

```
sudo darwin-rebuild --rollback
```

Restore the old lock file, then switch again:

```
cp /private/tmp/flake.lock.before nix/flake.lock
sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp
```

## Clean up old generations

Run this only after the update has been stable for a few days, because it removes the old generations and prevents rolling back to them.

```
sudo nix-collect-garbage -d
```
