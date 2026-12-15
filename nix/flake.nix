{
  description = "macOS setup: nix-darwin + home-manager + Homebrew casks";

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
      home = "/Users/${username}";
      dotfilesDir = "${home}/p/dotfiles";
      specialArgs = { inherit username home dotfilesDir; };
    in
    {
      # The platform is set in darwin.nix (nixpkgs.hostPlatform), as in the nix-darwin README.
      darwinConfigurations.mbp = nix-darwin.lib.darwinSystem {
        inherit specialArgs;
        modules = [
          ./darwin.nix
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
              extraSpecialArgs = specialArgs;
              users.${username} = import ./home.nix;
            };
          }
        ];
      };
    };
}
