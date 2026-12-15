{ username, home, ... }:
{
  # Determinate Nix manages the Nix daemon, so nix-darwin must not touch it.
  nix.enable = false;

  nixpkgs.hostPlatform = "aarch64-darwin";
  # Default state version of the current nix-darwin release (valid range 1-7).
  system.stateVersion = 7;
  system.primaryUser = username;

  users.users.${username}.home = home;

  programs.zsh.enable = true;

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      # "none" keeps anything installed by hand. Switch to "zap" once the list is complete.
      cleanup = "none";
    };

    # Non-official tap for AeroSpace. Homebrew 6 refuses to load formulae or casks
    # from an untrusted tap and aborts activation, so the tap must be marked trusted.
    taps = [
      {
        name = "nikitabobko/tap";
        trusted = true;
      }
    ];

    # Kept on Homebrew, same as the old Brewfile. Can move to nixpkgs later.
    brews = [
      "mpd"
      "herdr"
    ];

    casks = [
      "aerospace"
      "bitwarden"
      "caffeine"
      "dropbox"
      "font-hack-nerd-font"
      "font-victor-mono-nerd-font"
      "ghostty"
      "google-chrome"
      "iina"
      "karabiner-elements"
      "microsoft-auto-update"
      "microsoft-teams"
      "slack"
      "stats"
      "telegram"
    ];
  };
}
