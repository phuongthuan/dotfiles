{
  description = "Personal machine setup: nix-darwin on macOS, home-manager on macOS and Linux";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
  };

  outputs =
    inputs@{
      nixpkgs,
      nix-darwin,
      home-manager,
      nix-homebrew,
      ...
    }:
    let
      username = "thuan";
      linuxSystem = "x86_64-linux";

      # Values passed to every module. dotfilesDir and the agents path are derived from home.
      mkSpecialArgs = home: {
        inherit username home;
        dotfilesDir = "${home}/p/dotfiles";
      };
      darwinHome = "/Users/${username}";
      linuxHome = "/home/${username}";
    in
    {
      # macOS: system settings, Homebrew, and the user environment, applied with darwin-rebuild.
      darwinConfigurations.mbp = nix-darwin.lib.darwinSystem {
        specialArgs = mkSpecialArgs darwinHome;
        modules = [
          ./darwin/system.nix
          nix-homebrew.darwinModules.nix-homebrew
          {
            nix-homebrew = {
              enable = true;
              user = username;
              autoMigrate = true;
            };
          }
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = mkSpecialArgs darwinHome;
              users.${username}.imports = [
                ./common/home.nix
                ./darwin/home.nix
              ];
            };
          }
        ];
      };

      # Linux without NixOS: user environment only, applied with home-manager switch.
      homeConfigurations.linux = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.${linuxSystem};
        extraSpecialArgs = mkSpecialArgs linuxHome;
        modules = [
          ./common/home.nix
          ./linux/home.nix
        ];
      };
    };
}
