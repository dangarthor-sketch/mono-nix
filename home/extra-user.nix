# Usuarios creados desde Ajustes → Usuarios: el mismo escritorio Mono Nix que el
# principal, pero con Quickshell copiado al store (el repo vive en la carpeta
# del usuario principal y los demás no pueden leerla).
name: { lib, ... }:
{
  imports = [ ./default.nix ];
  home.username = lib.mkForce name;
  home.homeDirectory = lib.mkForce "/home/${name}";
  xdg.configFile."quickshell".source = lib.mkForce ../dotfiles/quickshell;
}
