# Sesión niri + Quickshell (Mono Nix): el único escritorio del sistema.
{ pkgs, lib, ... }:
{
  programs.niri = {
    enable = true;          # añade la sesión "niri" a SDDM (y la deja por defecto)
    useNautilus = false;    # selector de archivos GTK; no hace falta instalar Nautilus
  };

  # niri por defecto en SDDM
  services.displayManager.defaultSession = lib.mkForce "niri";

  # Servicios que usan la barra y la sesión niri (para que funcione también
  # instalando desde un NixOS mínimo, sin entorno gráfico).
  hardware.graphics.enable = true;          # aceleración gráfica (Mesa)
  security.polkit.enable = true;            # permisos (agente: polkit-kde-agent en home/niri.nix)
  security.pam.services.swaylock = { };     # pantalla de bloqueo de niri (swaylock, home/niri.nix)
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

  # Menú de apps para el «Abrir con» de Dolphin (XDG_MENU_PREFIX=plasma- en
  # home/niri.nix). Se copia el archivo para no arrastrar plasma-workspace.
  environment.etc."xdg/menus/plasma-applications.menu".source =
    pkgs.runCommand "plasma-applications-menu" { } ''
      cp ${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu $out
    '';

  environment.systemPackages = with pkgs; [
    quickshell          # barra / shell
    xwayland-satellite  # apps X11 (niri lo lanza solo si está en el PATH)
    fuzzel              # lanzador de apps
    swaybg              # fondo de pantalla
    ffmpegthumbnailer   # miniaturas de los fondos animados (vídeo)
    swayidle            # apagar pantalla por inactividad
    wlsunset            # luz nocturna (Ajustes → Pantalla)
    playerctl           # teclas multimedia
    pavucontrol         # mezclador (clic derecho en el volumen de la barra)
    mako                # notificaciones (se configura en home/niri.nix)
    brightnessctl       # teclas de brillo
    kitty               # terminal (Mod+Return)
    bluez               # bluetoothctl ("Más ajustes" del panel)
    kdePackages.dolphin               # archivos (Mod+E)
    kdePackages.systemsettings        # "Ajustes avanzados de KDE" (panel Ajustes)
    kdePackages.polkit-kde-agent-1    # ventana de contraseña de polkit
    kdePackages.breeze kdePackages.breeze-icons  # cursores, iconos y estilo de las apps Qt
    kdePackages.plasma-integration    # QT_QPA_PLATFORMTHEME=kde: colores MonoNix en las apps Qt
    kdePackages.qqc2-desktop-style    # aspecto de las apps Kirigami (Ajustes, Discover…)
    kdePackages.kio-extras kdePackages.kio-admin  # Dolphin: miniaturas, MTP, abrir como admin…
    kdePackages.ffmpegthumbs kdePackages.kdegraphics-thumbnailers  # miniaturas de vídeos y PDF

    # Para no tener que abrir la terminal (panel Herramientas, Ajustes…)
    wl-clipboard cliphist   # portapapeles con historial (Super+Ctrl+V)
    wf-recorder slurp       # grabar la pantalla o una zona (mono-record)
    libnotify               # notify-send: avisos de grabaciones, actualizaciones…
    jq                      # mono-updates.sh: leer flake.lock y la lista de kernels
    mission-center          # monitor del sistema gráfico (cerrar procesos colgados)
    kdePackages.plasma-nm   # ajustes de red avanzados (VPN, IP fija…) en systemsettings
    kdePackages.bluedevil   # ajustes de Bluetooth avanzados en systemsettings
    kdePackages.discover    # tienda de apps (Flatpak/Flathub) para instalar sin terminal
    kdePackages.kdialog     # «Elegir otra imagen…» del fondo (Ajustes → Apariencia)

  ];
}
