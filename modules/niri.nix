# Sesión niri + Quickshell (Mono Nix). Plasma sigue disponible en SDDM como respaldo.
{ pkgs, lib, ... }:
{
  programs.niri = {
    enable = true;          # añade la sesión "niri" a SDDM (y la deja por defecto)
    useNautilus = false;    # selector de archivos GTK; no hace falta instalar Nautilus
  };

  # niri por defecto en SDDM (Plasma sigue en la lista como respaldo)
  services.displayManager.defaultSession = lib.mkForce "niri";

  # Servicios que usan la barra y la sesión niri. Plasma ya los activa, pero se
  # declaran aquí para que niri funcione igual aunque se quite Plasma o se
  # instale desde un NixOS mínimo (sin entorno gráfico).
  hardware.graphics.enable = true;          # aceleración gráfica (Mesa)
  security.polkit.enable = true;            # permisos (agente: polkit-kde-agent en home/niri.nix)
  services.upower.enable = true;            # batería en la barra (Quickshell UPower)
  services.udisks2.enable = true;           # montar USB/discos desde Dolphin
  services.power-profiles-daemon.enable = true;
  hardware.bluetooth.enable = true;         # Bluetooth en la barra (Quickshell Bluetooth, bluetoothctl)
  networking.networkmanager.enable = true;  # wifi en la barra (Quickshell Networking)
  services.pipewire = { enable = true; pulse.enable = true; wireplumber.enable = true; };  # volumen y wpctl
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk pkgs.xdg-desktop-portal-gnome ];  # selector de archivos, capturas
  };
  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];  # tipografía de la barra y la terminal

  environment.systemPackages = with pkgs; [
    quickshell          # barra / shell
    xwayland-satellite  # apps X11 (niri lo lanza solo si está en el PATH)
    fuzzel              # lanzador de apps
    swaybg              # fondo de pantalla
    swayidle            # apagar pantalla por inactividad
    playerctl           # teclas multimedia
    pavucontrol         # mezclador (clic derecho en el volumen de la barra)
    mako                # notificaciones (se configura en home/niri.nix)
    brightnessctl       # teclas de brillo
    kitty               # terminal (Mod+Return)
    bluez               # bluetoothctl ("Más ajustes" del panel)
    kdePackages.dolphin               # archivos (Mod+E)
    kdePackages.systemsettings        # botón "Ajustes" del lanzador
    nwg-look            # temas GTK, iconos, cursor y fuentes (dock)
    wdisplays           # pantallas: posición, escala, resolución (dock)
    kdePackages.polkit-kde-agent-1    # ventana de contraseña de polkit
    kdePackages.breeze kdePackages.breeze-icons  # cursores e iconos

  ];
}
