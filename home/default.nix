{ inputs, user, pkgs, ... }:
{
  imports = [
    ./shell.nix
    ./kde.nix
    ./niri.nix
    ./vscode.nix
  ];

  home.username = user;
  home.homeDirectory = "/home/${user}";

  home.packages = [
    inputs.fetch.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # No cambiar: versión con la que se creó esta configuración de home-manager
  home.stateVersion = "26.11";
  programs.home-manager.enable = true;
}
