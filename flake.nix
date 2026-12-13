{
  description = "Mono Nix: escritorio NixOS minimalista en blanco y negro con niri y Quickshell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    fetch = {
      url = "github:areofyl/fetch";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, plasma-manager, fetch, ... }@inputs:
    let
      user = "usuario";   # ← CAMBIA esto por tu nombre de usuario de Linux

      # Crea un host: cada dispositivo tiene su carpeta en ./hosts/<nombre>
      mkHost = hostname: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs user hostname; };
        modules = [
          ./hosts/${hostname}/configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "hm-backup";
              extraSpecialArgs = { inherit inputs user hostname; };
              sharedModules = [ plasma-manager.homeModules.plasma-manager ];
              users.${user} = import ./home;
            };
          }
        ];
      };
    in
    {
      nixosConfigurations = {
        escritorio   = mkHost "escritorio";    # PC de escritorio con teclado normal (F1–F12 estándar)
        gigabyte-a16 = mkHost "gigabyte-a16";  # portátil GIGABYTE A16: Ryzen + RTX 5070 (PRIME)
      };
    };
}
