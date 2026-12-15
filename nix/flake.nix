{
  description = "Personal machine setup: nix-darwin and home-manager on macOS";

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
  };

  outputs =
    inputs@{
      nix-darwin,
      home-manager,
      ...
    }:
    let
      username = "thuan";

      # Values passed to every module. dotfilesDir and the agents path are derived from home.
      mkSpecialArgs = home: {
        inherit username home;
        dotfilesDir = "${home}/p/dotfiles";
      };
      darwinHome = "/Users/${username}";
    in
    {
      # macOS: system settings, apps, and the user environment, applied with darwin-rebuild.
      darwinConfigurations.mbp = nix-darwin.lib.darwinSystem {
        specialArgs = mkSpecialArgs darwinHome;
        modules = [
          ./darwin/system.nix
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              # If a file Home Manager manages already exists, rename it to <name>.backup instead of failing.
              backupFileExtension = "backup";
              extraSpecialArgs = mkSpecialArgs darwinHome;
              users.${username}.imports = [
                ./common/home.nix
                ./darwin/home.nix
              ];
            };
          }
        ];
      };
    };
}
