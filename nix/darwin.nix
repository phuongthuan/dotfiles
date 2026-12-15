{ username, home, ... }:
{
  # Determinate Nix manages the Nix daemon, so nix-darwin must not touch it.
  nix.enable = false;

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 6;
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

    taps = [ "nikitabobko/tap" ];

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
