{
  description = "NixOS Headless Configuration with Home Manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      config = import ./config.nix;
    in
    {
      nixosConfigurations.${config.system.hostname} = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { userConfig = config; };
        modules = [
          ./configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";
            home-manager.extraSpecialArgs = { userConfig = config; };
            home-manager.users.${config.user.username} = import ./home.nix;
          }
        ];
      };
    };
}