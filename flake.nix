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
      # Usuarios añadidos desde Ajustes → Usuarios (los escribe mono-users.sh)
      extraUsersOf = hostname:
        let f = ./hosts/${hostname}/users.json;
        in if builtins.pathExists f then builtins.fromJSON (builtins.readFile f) else [ ];

      mkHost = hostname: let extraUsers = extraUsersOf hostname; in nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs user hostname extraUsers; };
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
              # Tú con la config completa; los demás, el mismo escritorio (home/extra-user.nix)
              users = { ${user} = import ./home; }
                // builtins.listToAttrs (map (u: { name = u.name; value = import ./home/extra-user.nix u.name; }) extraUsers);
            };
          }
        ];
      };
    in
    {
      nixosConfigurations = {
        escritorio = mkHost "escritorio";  # PC de escritorio con teclado normal (F1–F12 estándar)
      };
    };
}
