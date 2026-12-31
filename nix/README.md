# nix

Nix configuration for the MacBook Pro (nix-darwin).

## Layout

- `flake.nix`: inputs and the `mbp` macOS host.
- `common/home.nix`: packages and symlinks for the user environment.
- `darwin/system.nix`: nix-darwin system settings, GUI apps, fonts, Oh My Zsh with its plugin, and the AeroSpace service.
  Karabiner-Elements is not installed by Nix, see [Apps installed by hand](#apps-installed-by-hand).
- `darwin/home.nix`: user files that only exist on macOS (AeroSpace, Karabiner, MPD).

The username is set once in `flake.nix`. The home directory is `/Users/<user>`.

## Tool ownership

- Nix (`nix-darwin` and `home-manager`) installs CLI tools, GUI apps, fonts, shell plugins, and the config symlinks.
  It also installs `mise`, the version manager.
- mise manages language runtimes (Node, Ruby, Lua) through `.tool-versions`.
  The EH repos pin versions that nixpkgs no longer provides, so mise stays for runtimes.
- Go comes from Nix (`go` in `common/home.nix`), because no repo pins it in `.tool-versions`.
- Nix is for this machine only. Team repos do not get a `flake.nix` or a Nix devShell.

## Bootstrap on a fresh Mac

1. Install Xcode Command Line Tools: `xcode-select --install`.
2. Install Determinate Nix (see https://docs.determinate.systems/).
   `darwin/system.nix` sets `nix.enable = false`, so nix-darwin leaves the Nix daemon to Determinate.
3. Create a new SSH key and add its public key to GitHub under Settings > SSH and GPG keys.
   Do not copy the private key from another Mac.

   ```bash
   ssh-keygen -t ed25519
   pbcopy < ~/.ssh/id_ed25519.pub
   ssh -T git@github.com
   ```

4. Clone the repos:

   ```bash
   git clone git@github.com:phuongthuan/dotfiles.git ~/p/dotfiles
   git clone git@github.com:phuongthuan/agents.git ~/p/agents
   ```

5. Restore the local-only files `zsh/eh.zsh` and `zsh/secret.zsh` from the encrypted backup, after the clone in step 4.
   Enter the backup passphrase when `openssl` asks for it:

   ```bash
   openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -in backup.enc | tar -C ~/p/dotfiles -xzf -
   ```

   Replace `backup.enc` with the path to the backup file.

6. Point the shell and git config at the repo. Nix does not link `~/.zprofile`, `~/.zshrc` or `~/.gitconfig`,
   because Aikido Endpoint Protection writes blocks into them. Keep those blocks and add these lines:

   ```bash
   # ~/.zprofile
   source ~/p/dotfiles/zsh/.zprofile

   # ~/.zshrc
   source ~/p/dotfiles/zsh/zshrc
   ```

   ```gitconfig
   # ~/.gitconfig
   [include]
     path = ~/p/dotfiles/.gitconfig
   ```

7. Build and activate:

   ```bash
   sudo nix run github:LnL7/nix-darwin/ae70586711ad0be3f5a17b542809c9bc190f207a#darwin-rebuild -- switch --flake ~/p/dotfiles/nix#mbp
   ```

   Use the nix-darwin revision pinned in `flake.lock`, so this switch matches the modules in the repo.
   The Determinate installer adds a `# Nix` block to `/etc/zshenv` and `/etc/zshrc`. If nix-darwin refuses to replace them,
   move them aside and run the switch again. `zsh/zshenv` loads the same Nix profile, so `nix` stays on PATH:

   ```bash
   sudo mv /etc/zshenv /etc/zshenv.before-nix-darwin
   sudo mv /etc/zshrc /etc/zshrc.before-nix-darwin
   ```

   Home Manager renames any existing file it would replace to `<name>.backup`, so check for `*.backup` files after the first switch.

8. After the first switch, use `darwin-rebuild` directly:

   ```bash
   sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp
   ```

## Manual steps not covered by Nix yet

- Rust toolchain via rustup, so that `~/.cargo/env` exists. `zshenv` skips it when missing, but cargo tools need it.
- `mise install` inside `~/p/dotfiles` to install Node, Lua and Ruby from `.tool-versions`.
- macOS only: grant Accessibility and Input Monitoring to AeroSpace and Karabiner-Elements.
- mpd does not start at login: `mpd` and `mpc` are installed, but no service runs them.
  The Mac mini still runs mpd with `brew services` until Homebrew is migrated to Nix.

### Apps installed by hand

Ghostty is not available in nixpkgs for macOS. Karabiner-Elements from nixpkgs installs only the app, not the helpers that macOS needs, so it does not work here. Install both from the vendor download.

Ghostty's checksum comes from Homebrew's cask metadata on 2026-12-15. Karabiner's comes from the sha256 digest on its GitHub release.
Check the downloaded file with `shasum -a 256 <file>`.

- Ghostty 1.4.0: [Ghostty.dmg](https://release.files.ghostty.org/1.4.0/Ghostty.dmg)
  - sha256: `3a02075dbd24318d778426af41dee5507d53ecc4578ede96912ec9ce6d18d3e8`
- Karabiner-Elements 17.0.0: [Karabiner-Elements-17.0.0.dmg](https://github.com/pqrs-org/Karabiner-Elements/releases/download/v17.0.0/Karabiner-Elements-17.0.0.dmg)
  - sha256: `97730c7d4dc831cf2fb5b5ee534ed19f885b205bf8470bf6b201f932046a53aa`

When a version changes, update the link and the checksum together.
Karabiner-Elements also needs its DriverKit extension approved in System Settings > General > Login Items & Extensions.

## Day to day

- Edit configs in `~/p/dotfiles`. Out-of-store symlinks mean changes take effect without a rebuild.
- Change CLI packages and shared user files in `common/home.nix`, GUI apps and fonts in `darwin/system.nix`, and macOS-only files in `darwin/home.nix`. Then run `darwin-rebuild switch`.
- Nix only sees git-tracked files, so run `git add` on new files before building.
- Package versions, Neovim included, change only when `flake.lock` changes, see [Updating packages](#updating-packages).
- Personal skills live in `~/p/agents/skills`. Each one is linked into `~/.claude/skills` by an activation step, so a new skill appears after `darwin-rebuild switch`.
  `aikido-device-protection` is skipped because another tool generates it. `~/.claude/skills` is a real directory, so `synced` and `.trash` are left alone.

## Updating packages

Update everything about every 3 months.
`nixpkgs` follows `nixpkgs-unstable`, so each update brings many changes.

1. Update all three inputs together, because nix-darwin and Home Manager are developed against a recent nixpkgs.

   ```bash
   cd ~/p/dotfiles/nix
   nix flake update
   ```

2. Build without activating, then read which versions change.

   ```bash
   darwin-rebuild build --flake ~/p/dotfiles/nix#mbp
   nix store diff-closures /run/current-system ./result
   ```

3. Activate the new system.

   ```bash
   sudo darwin-rebuild switch --flake ~/p/dotfiles/nix#mbp
   ```

4. Try Neovim, herdr and AeroSpace.
5. In step 7 of [Bootstrap on a fresh Mac](#bootstrap-on-a-fresh-mac), set the new nix-darwin revision.

   ```bash
   jq -r '.nodes["nix-darwin"].locked.rev' flake.lock
   ```

6. Commit `flake.lock` together with that change.

If the build or the new system is broken, run `git restore flake.lock` and switch again.
This works as long as the new `flake.lock` is not committed.

### Between the quarterly updates

Update earlier for a security fix in a tool such as `git` or `curl`, or when a tool stops working.
To run the newest version of one tool once, without changing the system:

```bash
nix run github:NixOS/nixpkgs/nixpkgs-unstable#yt-dlp -- <url>
```

### Not covered by `nix flake update`

- Determinate Nix: `sudo determinate-nixd upgrade`.
- Language runtimes that mise manages: change `.tool-versions`, then run `mise install`.
- Neovim plugins: run `:PackUpdate` inside Neovim.

## References

- [nix-darwin manual](https://nix-darwin.github.io/nix-darwin/manual/)
- [Home Manager manual](https://nix-community.github.io/home-manager/)
- [Determinate Nix documentation](https://docs.determinate.systems/)
