{ pkgs, lib, osConfig, ... }:
let
  dot = ../dotfiles;
  tr = es: en: if lib.hasPrefix "es" osConfig.i18n.defaultLocale then es else en;
  wallpaper = "${dot}/wallpapers/wave-3840x2160.png";
in
{
  # ── Archivos del tema (generados con ../scripts) ─────────
  xdg.dataFile = {
    "color-schemes/MonoNix.colors".source = "${dot}/color-schemes/MonoNix.colors";
    "plasma/desktoptheme/mononix".source = "${dot}/plasma-theme";
    "kwin/effects/mononixwindows".source = "${dot}/kwin-effect";
    "kwin/scripts/mononixpanelautohide".source = "${dot}/kwin-script-autohide";
    "plasma/plasmoids/org.mononix.usage".source = "${dot}/plasmoid-usage";
    "konsole/MonoNix.colorscheme".source = "${dot}/konsole/MonoNix.colorscheme";
    "konsole/MonoNix.profile".source = "${dot}/konsole/MonoNix.profile";
    "wallpapers/mononix-wave.png".source = "${dot}/wallpapers/wave-3840x2160.png";
    "wallpapers/mononix-contours.jpg".source = "${dot}/wallpapers/contours-3840x2160.jpg";
  };

  # ── Salvapantallas en KDE ───────────────────────────────
  # niri arranca mono-idle él solo (niri.nix); en Plasma lo arranca este autostart.
  xdg.configFile."autostart/mono-idle.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Mono Nix: salvapantallas por inactividad
    Exec=mono-idle
    OnlyShowIn=KDE;
    NoDisplay=true
  '';
  # ── «Imagen del día» de fondo (como en niri) ───────────
  # mono-potd (niri.nix) la baja al tener internet y la pone de fondo de
  # Plasma mientras no se elija otro en KDE.
  xdg.configFile."autostart/mono-potd.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Mono Nix: imagen del día
    Exec=mono-potd
    OnlyShowIn=KDE;
    NoDisplay=true
  '';
  # ── Buscar actualizaciones al entrar (como en niri) ─────
  # mono-updates-window (niri.nix) espera a tener internet y abre la ventana;
  # la regla de KWin de abajo la manda al escritorio 4 sin quitar el foco.
  xdg.configFile."autostart/mono-updates.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Mono Nix: buscar actualizaciones
    Exec=mono-updates-window
    OnlyShowIn=KDE;
    NoDisplay=true
  '';
  # Para buscarlas a mano (en niri también está en Ajustes → Sistema)
  xdg.desktopEntries.mono-updates = {
    name = tr "Buscar actualizaciones" "Check for updates";
    comment = tr "Sistema, kernel, git del repo y Flatpak" "System, kernel, repo git and Flatpak";
    exec = "mono-updates-window now";
    icon = "system-software-update";
    categories = [ "System" ];
    settings.Keywords = "update;updates;actualizar;actualizaciones;nixos;flatpak;";
  };
  # kdotool: el botón «Ver» del aviso lleva a la ventana (escritorio 4)
  home.packages = [ pkgs.kdotool ];

  # «Salvapantallas» en el menú de apps (Plasma, fuzzel y el lanzador de Quickshell)
  xdg.desktopEntries.mono-screensaver = {
    name = "Salvapantallas";
    genericName = "Logo de NixOS girando en 3D";
    comment = "Se quita al mover el ratón o tocar una tecla";
    exec = "mono-screensaver";
    icon = "nix-snowflake";
    categories = [ "Utility" ];
    settings.Keywords = "screensaver;salvapantallas;nixos;fetch;";
  };

  # ── Touchpad: desplazamiento natural (como en niri) ─────
  # KDE lo guarda por dispositivo (fabricante, modelo y nombre), así que no se
  # puede poner uno fijo que valga para cualquier portátil: al reconstruir se
  # buscan los touchpads de este equipo y se activa en los que aún no tengan
  # ajuste (lo que cambies en los Ajustes del sistema se respeta). Vale desde
  # el siguiente inicio de sesión de Plasma.
  home.activation.monoTouchpad = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    [ -r /proc/bus/input/devices ] && ${pkgs.gawk}/bin/awk '
      /^I:/ { v = p = ""; for (i = 1; i <= NF; i++) { split($i, kv, "="); if (kv[1] == "Vendor") v = kv[2]; if (kv[1] == "Product") p = kv[2] } }
      /^N: Name=/ { n = substr($0, 10, length($0) - 10); if (tolower(n) ~ /touchpad/ && v != "") printf "%d\t%d\t%s\n", strtonum("0x" v), strtonum("0x" p), n }
    ' /proc/bus/input/devices | sort -u | while IFS="$(printf '\t')" read -r vid pid name; do
      g="--file kcminputrc --group Libinput --group $vid --group $pid --group"
      if [ -z "$(${pkgs.kdePackages.kconfig}/bin/kreadconfig6 $g "$name" --key NaturalScroll)" ]; then
        run ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 $g "$name" --key NaturalScroll true
      fi
    done
  '';

  programs.plasma = {
    enable = true;

    workspace = {
      lookAndFeel = "org.kde.breezedark.desktop";
      colorScheme = "MonoNix";
      theme = "mononix";
      wallpaper = wallpaper;
    };

    # ── Pantalla de bloqueo ────────────────────────────────
    kscreenlocker = {
      autoLock = true;
      timeout = 10;                 # minutos sin actividad
      lockOnResume = true;          # al volver de suspensión
      passwordRequiredDelay = 5;    # segundos de gracia sin contraseña
      appearance = {
        wallpaper = "${dot}/wallpapers/wave-lock-3840x2160.png";
        alwaysShowClock = true;
        showMediaControls = true;
      };
    };

    # ── Salvapantallas (mono-screensaver, ver niri.nix) ────
    # Sale a los 5 min sin actividad (lo lanza mono-idle, autoarrancado abajo),
    # antes del bloqueo de los 10 min. Sin oscurecer la pantalla, que si no
    # el logo se vería apagado.
    powerdevil = {
      AC.dimDisplay.enable = false;
      battery.dimDisplay.enable = false;
    };

    fonts.fixedWidth = {
      family = "JetBrainsMono Nerd Font";
      pointSize = 10;
    };

    kwin.virtualDesktops = {
      number = 4;
      rows = 1;
      names = [ "1" "2" "3" "4" ];
    };

    # Ctrl+Alt+T y Super+Enter abren kitty (y no Konsole)
    shortcuts = {
      "services/kitty.desktop"."_launch" = [ "Ctrl+Alt+T" "Meta+Return" ];
      "services/org.kde.konsole.desktop"."_launch" = [ ];
      # Toque corto de Super: keyd lo convierte en F13 (Qt la ve como "Tools")
      plasmashell."activate application launcher" = [ "Meta" "Alt+F1" "Tools" "F13" ];
      # Ajustes del sistema reclama "Tools" por defecto (X-KDE-Shortcuts=Tools,Meta+I)
      # y le roba el toque de Super al lanzador: le dejamos solo Meta+I.
      "services/systemsettings.desktop"."_launch" = [ "Meta+I" ];
    };

    # ── Paneles ────────────────────────────────────────────
    panels = [
      # Barra de tareas inferior: menú y apps a la izquierda; uso (desplegable), wifi, brillo, bandeja y reloj a la derecha.
      # Flotante: píldora redondeada separada del borde, translúcida con desenfoque
      # y un filo de luz arriba (tema mononix, scripts/gen_panel_theme.py).
      {
        location = "bottom";
        height = 46;
        floating = true;
        # Fija; el script de KWin «mononixpanelautohide» la pasa a ocultarse
        # sola mientras haya una ventana que ocupe todo el alto de la pantalla
        hiding = "none";
        # Solo tan ancha como su contenido y centrada: flota en medio, no de lado a lado
        lengthMode = "fit";
        alignment = "center";
        opacity = "translucent";
        widgets = [
          {
            name = "org.kde.plasma.kickoff";
            config.General = { icon = "nix-snowflake"; alphaSort = true; };
          }
          {
            name = "org.kde.plasma.icontasks";
            config.General = {
              launchers = [
                "applications:firefox.desktop"
                "applications:spotify.desktop"
                "applications:kitty.desktop"
                "applications:org.kde.dolphin.desktop"
                "applications:code.desktop"
                "applications:md.obsidian.Obsidian.desktop"
                "applications:systemsettings.desktop"
              ];
              iconSpacing = 2;
              maxStripes = 1;
              indicateAudioStreams = true;
              # Sin estirarse: los iconos van juntos y el hueco queda solo antes de los ajustes
              fill = false;
            };
          }
          # Hueco entre el bloque de apps y el de ajustes rápidos (como en Windows)
          {
            name = "org.kde.plasma.panelspacer";
            config.General = { expanding = false; length = 56; };
          }
          # CPU, RAM y disco: un icono que abre un desplegable (plasmoide propio)
          "org.mononix.usage"
          "org.kde.plasma.marginsseparator"
          {
            # Siempre a la vista a la derecha: wifi y brillo (el resto, según haga falta)
            systemTray.items.shown = [
              "org.kde.plasma.networkmanagement"
              "org.kde.plasma.brightness"
            ];
            systemTray.items.hidden = [
              "org.kde.kdeconnect"
              "org.kde.merkuro.contact.applet"
              "org.kde.plasma.clipboard"   # portapapeles: dentro del desplegable
            ];
          }
          "org.kde.plasma.marginsseparator"
          {
            name = "org.kde.plasma.digitalclock";
            config.Appearance = {
              showDate = true;
              dateDisplayFormat = "BelowTime";   # fecha debajo de la hora
              dateFormat = "custom";
              customDateFormat = "dd/MM/yyyy";
              use24hFormat = 2;                  # siempre 24 h
              showSeconds = 0;
              autoFontAndSize = false;
              fontFamily = "JetBrainsMono Nerd Font";
              fontWeight = 400;
              fontSize = 10;
            };
          }
          "org.kde.plasma.showdesktop"
        ];
      }
      # Arriba, en el centro: solo los escritorios, como desplegable que se
      # oculta solo (aparece al llevar el ratón al borde de arriba)
      {
        location = "top";
        height = 26;
        floating = true;
        hiding = "autohide";
        lengthMode = "fit";
        alignment = "center";
        opacity = "translucent";
        widgets = [
          {
            name = "org.kde.plasma.pager";
            config.General = { displayedText = "Number"; showWindowIcons = false; };
          }
        ];
      }
    ];

    # ── Claves sueltas de configuración ────────────────────
    configFile = {
      kdeglobals = {
        General = {
          TerminalApplication = "kitty";
          TerminalService = "kitty.desktop";
          BrowserApplication = "firefox.desktop";
          accentColorFromWallpaper = false;
        };
        WM.activeFont = "JetBrainsMono Nerd Font,10,-1,5,800,0,0,0,0,0,0,0,0,0,0,1,ExtraBold";
      };

      konsolerc."Desktop Entry".DefaultProfile = "MonoNix.profile";

      breezerc = {
        Common = {
          OutlineIntensity = "OutlineHigh";
          ShadowSize = "ShadowLarge";
          ShadowStrength = 220;
        };
        Windeco = {
          ButtonSize = "ButtonSmall";
          DrawBackgroundGradient = false;
          TitleAlignment = "AlignLeft";
        };
      };

      kwinrc = {
        "org.kde.kdecoration2" = {
          ButtonsOnLeft = "";
          ButtonsOnRight = "IAX";
        };
        Plugins = {
          blurEnabled = true;
          fadedesktopEnabled = false;
          glideEnabled = false;
          magiclampEnabled = true;
          maximizeEnabled = true;
          mononixwindowsEnabled = true;
          mononixpanelautohideEnabled = true;
          scaleEnabled = false;
          slideEnabled = true;
          squashEnabled = false;
          translucencyEnabled = true;
          wobblywindowsEnabled = true;
        };
        Effect-blur = { BlurStrength = 11; NoiseStrength = 3; };
        Effect-magiclamp.AnimationDuration = 320;
        Effect-slide = { HorizontalGap = 40; SlideBackground = false; };
        Effect-translucency = {
          ComboboxPopups = 90;
          Dialogs = 92;
          DropdownMenus = 90;
          Inactive = 82;
          IndividualMenuConfig = true;
          Menus = 90;
          MoveResize = 70;
          PopupMenus = 90;
          TornOffMenus = 90;
        };
        Effect-wobblywindows = {
          Drag = 82;
          MoveFactor = 12;
          MoveWobble = true;
          ResizeWobble = false;
          Stiffness = 9;
        };
      };

      # Dolphin, Ajustes, Kate y Obsidian al 92 % aun estando activas; VS Code al 97 %
      kwinrulesrc = {
        General = {
          count = 3;
          rules = "mononix-opacity,mononix-vscode,mononix-updates";
          Order = "mononix-opacity,mononix-vscode,mononix-updates";   # KWin 6.8 lee la lista de aquí
        };
        mononix-opacity = {
          Description = "Mono Nix: transparencia activa";
          opacityactive = 92;
          opacityactiverule = 2;
          wmclass = "dolphin|systemsettings|kate|obsidian";
          wmclasscomplete = false;
          wmclassmatch = 3;
        };
        mononix-vscode = {
          Description = "Mono Nix: VS Code casi opaco";
          opacityactive = 97;
          opacityactiverule = 2;
          opacityinactive = 95;
          opacityinactiverule = 2;
          wmclass = "^code$";
          wmclasscomplete = false;
          wmclassmatch = 3;
        };
        # Búsqueda de actualizaciones al entrar: en el escritorio 4 y sin
        # quitar el foco (la de «Buscar actualizaciones» a mano, mono-updates-now,
        # se abre normal en el escritorio actual)
        mononix-updates = {
          Description = "Mono Nix: actualizaciones en el escritorio 4";
          wmclass = "mono-updates";
          wmclasscomplete = false;
          wmclassmatch = 1;          # exacta
          desktops = "Desktop_4";
          desktopsrule = 3;          # al abrirse
          fsplevel = 4;              # prevención de robo de foco: extrema
          fsplevelrule = 2;          # forzar
        };
      };
    };
  };
}
