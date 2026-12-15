# nix

Nix configuration for the MacBook Pro (nix-darwin).
Linux is not set up yet. See "Adding Linux later" below.

Status: not built or activated yet.
Validate it on a machine before relying on it.

## Layout

- `flake.nix`: inputs and the `mbp` macOS host.
- `common/home.nix`: packages and symlinks for the user environment.
- `darwin/system.nix`: nix-darwin system settings, GUI apps, fonts, and the AeroSpace and Karabiner services.
- `darwin/home.nix`: user files that only exist on macOS (AeroSpace, Karabiner, MPD).

The username is set once in `flake.nix`. The home directory is `/Users/<user>`.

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

## Manual steps not covered by Nix yet

- Oh My Zsh and the `zsh-autosuggestions` plugin in `~/.oh-my-zsh/custom/plugins`.
- Rust toolchain via rustup, so that `~/.cargo/env` exists (`zshenv` sources it).
- `mise install` inside `~/p/dotfiles` to install Node, Lua and Ruby from `.tool-versions`.
- Neovim through `nvimv`.
- macOS only: grant Accessibility and Input Monitoring to AeroSpace and Karabiner-Elements.

### Apps installed by hand

Ghostty is not available in nixpkgs for macOS, so install it from the vendor download.

Versions and checksums come from Homebrew's cask metadata on 2026-12-15.
Check the downloaded file with `shasum -a 256 <file>`.

| App | Version | Download | sha256 |
|---|---|---|---|
| Ghostty | 1.4.0 | https://release.files.ghostty.org/1.4.0/Ghostty.dmg | 3a02075dbd24318d778426af41dee5507d53ecc4578ede96912ec9ce6d18d3e8 |

When a version changes, update this table and the checksum together.

## Day to day

- Edit configs in `~/p/dotfiles`. Out-of-store symlinks mean changes take effect without a rebuild.
- Change CLI packages and shared user files in `common/home.nix`, GUI apps and fonts in `darwin/system.nix`, and macOS-only files in `darwin/home.nix`. Then run `darwin-rebuild switch`.
- Nix only sees git-tracked files, so run `git add` on new files before building.

## Adding Linux later

1. Add `linux/home.nix` with the Linux-only user files.
2. Add a `homeConfigurations.linux` output to `flake.nix` that uses `common/home.nix` and `linux/home.nix`. Use `home-manager.lib.homeManagerConfiguration` with `pkgs = nixpkgs.legacyPackages.x86_64-linux`.
3. Move macOS-only settings out of the shared files first, such as the `osxkeychain` credential helper in `.gitconfig` and `pbcopy` in the zsh helpers.
4. NixOS would need a separate `nixosConfigurations` output with system-level settings.

## References

- [nix-darwin manual](https://nix-darwin.github.io/nix-darwin/manual/)
- [Home Manager manual](https://nix-community.github.io/home-manager/)
- [Determinate Nix documentation](https://docs.determinate.systems/)
