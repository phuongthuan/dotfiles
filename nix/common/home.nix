{
  config,
  pkgs,
  username,
  home,
  dotfilesDir,
  ...
}:
let
  # Out-of-store symlinks point at the live repo, so edits apply without a rebuild.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/${path}";
in
{
  # Shared user files. macOS-only files live in darwin/.
  home = {
    inherit username;
    homeDirectory = home;
    # Latest released Home Manager state version, for a fresh install.
    stateVersion = "26.11";

    packages = with pkgs; [
      bat
      bitwarden-cli
      cocoapods
      curl
      defaultbrowser
      fd
      fzf
      gh
      git
      gitleaks
      go
      herdr
      imagemagick
      jq
      libyaml
      macmon
      mise
      mpc
      mpd
      mpv
      nixfmt
      ripgrep
      starship
      tailscale
      tealdeer
      tree
      watchman
      wget
      yt-dlp
      zoxide
    ];

    file = {
      # ~/.dotfiles is referenced by zprofile (SECRET_ENV_FILE, DOTFILES).
      ".dotfiles".source = config.lib.file.mkOutOfStoreSymlink dotfilesDir;

      ".zshenv".source = link "zsh/zshenv";
      ".zprofile".source = link "zsh/.zprofile";
      ".zshrc".source = link "zsh/zshrc";
      ".gitconfig".source = link ".gitconfig";
      ".gitignore".source = link ".gitignore";
      ".tool-versions".source = link ".tool-versions";

      # Claude Code skills live in the agents repo.
      ".claude/skills".source = config.lib.file.mkOutOfStoreSymlink "${home}/p/agents/skills";

      ".config/zsh".source = link "zsh";
      ".config/nvim".source = link "nvim";
      ".config/ghostty".source = link "ghostty";
      ".config/starship".source = link "starship";

      # Link only config files. These directories also hold runtime state (sockets, logs, database).
      ".config/herdr/config.toml".source = link "herdr/config.toml";
    };
  };

  programs.home-manager.enable = true;
}
