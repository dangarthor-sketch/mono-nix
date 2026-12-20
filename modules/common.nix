# Configuración común a todos los equipos (paquetes, idioma, sonido, usuario, Nix…).
# Lo específico de cada máquina va en hosts/<host>/configuration.nix.
{ config, pkgs, user, ... }:

{
  imports = [
    ./boot-theme.nix   # GRUB + SDDM con el tema Mono Nix
    ./niri.nix         # sesión niri + Quickshell
    ./artcraft.nix     # ofimática ArtCraft: Word, Grid, Deck, Pdf y DesignCraft
    ./gpu.nix          # drivers de gráfica (cada host elige con mono.gpu.driver)
    ./users.nix        # usuarios de Ajustes → Usuarios y programas compartidos
  ];

  # Cargador de arranque: GRUB EFI (configurado en modules/boot-theme.nix)
  boot.loader.efi.canTouchEfiVariables = true;

  # Kernel más reciente (con NVIDIA, modules/gpu.nix vuelve al LTS si el
  # driver aún no lo soporta)
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Madrid";

  # Select internationalisation properties.
  i18n.defaultLocale = "es_ES.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "es_ES.UTF-8";
    LC_IDENTIFICATION = "es_ES.UTF-8";
    LC_MEASUREMENT = "es_ES.UTF-8";
    LC_MONETARY = "es_ES.UTF-8";
    LC_NAME = "es_ES.UTF-8";
    LC_NUMERIC = "es_ES.UTF-8";
    LC_PAPER = "es_ES.UTF-8";
    LC_TELEPHONE = "es_ES.UTF-8";
    LC_TIME = "es_ES.UTF-8";
  };

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  services.xserver.enable = true;

  # Pantalla de inicio de sesión (SDDM con el tema Mono Nix, modules/boot-theme.nix)
  services.displayManager.sddm.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "es";
    variant = "";
  };

  # Configure console keymap
  console.keyMap = "es";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  # Guardar/restaurar los niveles de alsamixer entre reinicios (alsactl store/restore)
  hardware.alsa.enablePersistence = true;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.${user} = {
    isNormalUser = true;
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [
      kdePackages.kate
    #  thunderbird
    ];
  };

  # Install firefox.
  programs.firefox.enable = true;

  # KDE Connect: conectar el móvil (notificaciones, archivos, portapapeles)
  programs.kdeconnect.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
  environment.localBinInPath = true;
  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    # Terminal básica
    vim neovim git wget curl unzip zip p7zip
    htop btop fastfetch tree
    ripgrep fd fzf bat eza tldr

    # Hardware y diagnóstico
    alsa-utils      # alsamixer, aplay
    pciutils        # lspci
    usbutils        # lsusb
    lshw
    brightnessctl
    powertop

    # Apps de KDE (funcionan en niri)
    kdePackages.kate
    kdePackages.ark
    kdePackages.filelight
    kdePackages.partitionmanager
    kdePackages.kcalc

    # Aplicaciones
    vlc mpv
    kitty           # terminal
    spotify
    obsidian        # notas
    # VS Code: lo instala home-manager (home/vscode.nix), versión FHS
    vesktop         # Discord
    wl-clipboard    # copiar/pegar desde terminal en Wayland (wl-copy / wl-paste)

    # Utilidades de terminal extra
    lazygit         # interfaz TUI para git
    gh              # CLI de GitHub
    zoxide          # 'cd' inteligente (z carpeta)
    ncdu            # ver qué ocupa espacio en disco

    # Frikadas de terminal
    cava            # visualizador de audio
    cmatrix         # efecto Matrix
    peaclock        # reloj en la terminal

    # Desarrollo / uni
    gcc gnumake
    (python3.withPackages (ps: with ps; [ numpy matplotlib ]))
    claude-code
  ];

  # Firmware de todo (incluye el audio Intel)
  hardware.enableAllFirmware = true;

  # Flatpak por si algo no está en nixpkgs
  services.flatpak.enable = true;
  # Flathub ya añadido, para instalar apps desde Discover sin tocar la terminal
  systemd.services.flathub-remote = {
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.flatpak ];
    script = "flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo";
    serviceConfig = { Type = "oneshot"; Restart = "on-failure"; RestartSec = 30; };
  };

  # Fuentes
  fonts.packages = with pkgs; [
    noto-fonts noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];

  # Flakes y limpieza automática
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  # Deduplicar archivos idénticos del store (ahorra espacio en disco)
  nix.settings.auto-optimise-store = true;

  # Swap comprimido en RAM (ayuda en equipos con poca memoria)
  zramSwap.enable = true;

  # Bluetooth (auriculares, ratón...)
  hardware.bluetooth.enable = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

}
