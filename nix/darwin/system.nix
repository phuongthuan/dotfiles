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
  # Slack is unfree.
  nixpkgs.config.allowUnfree = true;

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
    iina
    slack
    stats
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.hack
    nerd-fonts.victor-mono
  ];

  # Both modules install the app. Configuration files come from darwin/home.nix.
  # AeroSpace reads ~/.config/aerospace/aerospace.toml because no settings are set here.
  services.aerospace.enable = true;
  services.karabiner-elements.enable = true;
}
