# Usuarios añadidos sin terminal (Ajustes → Usuarios) y programas compartidos.
#
# La lista está en hosts/<equipo>/users.json, que edita
# dotfiles/quickshell/scripts/mono-users.sh:
#   [ { "name": "ana", "description": "Ana López", "admin": false } ]
# Las contraseñas no van al repo: se ponen con chpasswd al aplicar
# (users.mutableUsers = true las conserva entre reconstrucciones).
{ lib, pkgs, extraUsers ? [ ], ... }:
{
  users.mutableUsers = true;

  users.users = lib.listToAttrs (map (u: lib.nameValuePair u.name {
    isNormalUser = true;
    description = u.description or "";
    extraGroups = [ "networkmanager" "video" ] ++ lib.optional (u.admin or false) "wheel";
  }) extraUsers);

  # Programas compartidos: cada usuario publica aquí la lista de lo que ha
  # instalado solo para él (mono-share.sh); los demás lo ven en el lanzador y
  # lo abren con la contraseña del dueño (se ejecuta con su cuenta, vía su).
  # 1777: cada uno crea su carpeta y solo él puede tocarla.
  systemd.tmpfiles.rules = [
    "d /var/lib/mono-nix 0755 root root -"
    "d /var/lib/mono-nix/shared 1777 root root -"
  ];

  environment.systemPackages = with pkgs; [
    mkpasswd               # cifrar la contraseña antes de guardarla (mono-users.sh)
    acl                    # setfacl: dejar que el dueño abra ventanas en tu sesión
    (lib.lowPrio python3)  # mono-runas.py (escribe la contraseña en su)
  ];
}
