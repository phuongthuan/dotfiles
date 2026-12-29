{
  pkgs,
  username,
  home,
  ...
}:
let
  # Oh My Zsh loads custom plugins from $ZSH_CUSTOM/plugins.
  zshCustom = pkgs.runCommand "oh-my-zsh-custom" { } ''
    mkdir -p $out/plugins
    ln -s ${pkgs.zsh-autosuggestions}/share/zsh/plugins/zsh-autosuggestions $out/plugins/zsh-autosuggestions
  '';
in
{
  # Determinate Nix manages the Nix daemon, so nix-darwin must not touch it.
  nix.enable = false;
  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true; # Slack is unfree.

  # Default state version of the current nix-darwin release (valid range 1-7).
  system.stateVersion = 7;
  system.primaryUser = username;

  users.users.${username}.home = home;

  programs.zsh.enable = true;

  # Oh My Zsh comes from nixpkgs. nix-darwin exports these in /etc/zshenv, before ~/.zshenv.
  environment.variables = {
    ZSH = "${pkgs.oh-my-zsh}/share/oh-my-zsh";
    ZSH_CUSTOM = "${zshCustom}";
    ZSH_CACHE_DIR = "$HOME/.cache/oh-my-zsh";
  };

  # GUI apps from nixpkgs. nix-darwin links them into /Applications/Nix Apps.
  environment.systemPackages = with pkgs; [
    espanso
    iina
    slack
    stats
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.hack
    nerd-fonts.victor-mono
  ];

  # The AeroSpace module installs the app and runs it with --config-path. With no settings, the module writes
  # its own default config to the Nix store, so the repo config was ignored. Read the repo file here instead.
  # Unlike an out-of-store symlink, a change to aerospace/aerospace.toml needs darwin-rebuild switch.
  services.aerospace = {
    enable = true;
    settings = builtins.fromTOML (builtins.readFile ../../aerospace/aerospace.toml);
  };

  system.defaults = {
    # Keyboard repeat. Takes effect after logout.
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      KeyRepeat = 2;
      InitialKeyRepeat = 15;
      # false: F1 to F12 send the hardware features (brightness, volume). Hold fn for the F-keys.
      # true: F1 to F12 are standard F-keys. System Settings > Keyboard > Function Keys.
      "com.apple.keyboard.fnState" = false;
    };

    finder = {
      FXPreferredViewStyle = "clmv"; # Column view. "Nlsv" is list, "icnv" icons, "Flwv" gallery.
      AppleShowAllFiles = true; # Show hidden files.
      CreateDesktop = false; # Hide icons on the desktop.
    };

    # Screenshots are saved here. darwin/home.nix creates the folder.
    screencapture.location = "${home}/Pictures/Screenshots";
    trackpad = {
      Clicking = true;
      # System Settings > Accessibility > Pointer Control > Trackpad Options > "Use trackpad for dragging",
      # with "Dragging style" set to "Three Finger Drag".
      Dragging = true;
      TrackpadThreeFingerDrag = true; # Drag windows and items with three fingers.
    };
    dock.autohide = true;

    # Hide two menu bar icons. Spotlight stays available with Cmd+Space, and input sources still switch with
    # their shortcut. The keys were read from the live defaults on macOS 26.
    CustomUserPreferences = {
      "com.apple.Spotlight" = {
        "NSStatusItem VisibleCC Item-0" = false; # Spotlight menu bar icon
      };
      "com.apple.TextInputMenu" = {
        visible = false; # Input source menu bar icon
      };
    };
  };
}
