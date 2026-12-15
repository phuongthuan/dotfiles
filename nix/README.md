# nix

Nix configuration for the MacBook Pro (nix-darwin) and for a non-NixOS Linux machine (home-manager only).

Status: not built or activated yet.
Validate it on a machine before relying on it.

## Layout

- `flake.nix`: inputs, the `mbp` macOS host and the `linux` home-manager configuration.
- `common/home.nix`: packages and symlinks shared by every machine.
- `darwin/system.nix`: nix-darwin system settings and the Homebrew list.
- `darwin/home.nix`: user files that only exist on macOS (AeroSpace, Karabiner, MPD).
- `linux/home.nix`: user files that only exist on Linux. Empty for now.
- `../zsh/platform/`: macOS environment snippets, sourced from `zshenv` and `.zprofile` when `$OSTYPE` is `darwin*`.

The username is set once in `flake.nix`. The home directory is `/Users/<user>` on macOS and `/home/<user>` on Linux.

## Bootstrap on a fresh Mac

1. Install Xcode Command Line Tools: `xcode-select --install`.
2. Install Determinate Nix (see https://docs.determinate.systems/).
   `darwin/system.nix` sets `nix.enable = false`, so nix-darwin leaves the Nix daemon to Determinate.
3. Restore `~/.ssh` from backup, or create a new key and add it to GitHub.
4. Clone the repos:

   ```bash
   git clone git@github.com:phuongthuan/dotfiles.git ~/p/dotfiles
   git -C ~/p/dotfiles switch nix-darwin
   git clone git@github.com:phuongthuan/agents.git ~/p/agents
   ```

5. Restore the local-only files `zsh/eh.zsh` and `zsh/secret.zsh` from backup.
6. Build and activate:

   ```bash
   sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/p/dotfiles/nix#mbp
   ```

7. After the first switch, use `darwin-rebuild` directly:

   ```bash
   sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp
   ```

8. Commit `nix/flake.lock` once it has been generated.

## Bootstrap on Linux (not NixOS)

Not tested yet.

1. Install Determinate Nix. Its installer supports Linux through systemd.
2. Clone `dotfiles` (branch `nix-darwin`) and `agents` as above.
3. Restore `zsh/eh.zsh` and `zsh/secret.zsh` from backup.
4. Apply the user environment:

   ```bash
   nix run home-manager/master -- switch --flake ~/p/dotfiles/nix#linux
   ```

5. Later, use `home-manager switch --flake ~/p/dotfiles/nix#linux`.

NixOS is not covered yet. It would need a `nixosConfigurations` output with system-level settings.

## Manual steps not covered by Nix yet

- Oh My Zsh and the `zsh-autosuggestions` plugin in `~/.oh-my-zsh/custom/plugins`.
- Rust toolchain via rustup, so that `~/.cargo/env` exists (`zshenv` sources it).
- `mise install` inside `~/p/dotfiles` to install Node, Lua and Ruby from `.tool-versions`.
- Neovim through `nvimv`.
- tmux plugins: start tmux and press `` ` + I ``.
- macOS only: grant Accessibility and Input Monitoring to AeroSpace and Karabiner-Elements.

## Day to day

- Edit configs in `~/p/dotfiles`. Out-of-store symlinks mean changes take effect without a rebuild.
- On macOS, change packages, casks or brews in `darwin/system.nix`, shared user files in `common/home.nix`, and macOS-only files in `darwin/home.nix`. Then run `darwin-rebuild switch`.
- On Linux, use `common/home.nix` and `linux/home.nix`, then run `home-manager switch`.
- Nix only sees git-tracked files, so run `git add` on new files before building.

## References

- [nix-darwin manual](https://nix-darwin.github.io/nix-darwin/manual/)
- [Home Manager manual](https://nix-community.github.io/home-manager/)
- [nix-homebrew](https://github.com/zhaofengli/nix-homebrew)
- [Determinate Nix documentation](https://docs.determinate.systems/)
