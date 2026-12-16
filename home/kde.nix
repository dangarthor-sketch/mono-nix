{ pkgs, ... }:
let
  dot = ../dotfiles;
  wallpaper = "${dot}/wallpapers/wave-3840x2160.png";
in
{
  # ── Archivos del tema (generados con ../scripts) ─────────
  xdg.dataFile = {
    "color-schemes/MonoNix.colors".source = "${dot}/color-schemes/MonoNix.colors";
    "plasma/desktoptheme/mononix".source = "${dot}/plasma-theme";
    "kwin/effects/mononixwindows".source = "${dot}/kwin-effect";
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

  programs.plasma = {
    enable = true;

    workspace = {
      lookAndFeel = "org.kde.breezedark.desktop";
      colorScheme = "MonoNix";
      theme = "mononix";
      wallpaper = wallpaper;
    };

    # ── Trackpad: scroll invertido (natural) ───────────────
    input.touchpads = [{
      name = "Elan Touchpad";
      vendorId = "04f3";
      productId = "00c0";
      naturalScroll = true;
    }];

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
      # Barra de tareas inferior: menú y apps a la izquierda; uso, wifi, brillo, bandeja y reloj a la derecha.
      # Flotante: píldora redondeada separada del borde, translúcida con desenfoque
      # y un filo de luz arriba (tema mononix, scripts/gen_panel_theme.py).
      {
        location = "bottom";
        height = 46;
        floating = true;
        hiding = "none";
        lengthMode = "fill";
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
                "applications:com.brave.Browser.desktop"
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
              fill = true;
            };
          }
          # CPU, RAM y disco como icono + % (plasmoide propio)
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
          BrowserApplication = "brave-browser.desktop";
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

      # Dolphin, Ajustes, Kate, Obsidian y VS Code al 92 % aun estando activas
      kwinrulesrc = {
        General = { count = 1; rules = "mononix-opacity"; };
        mononix-opacity = {
          Description = "Mono Nix: transparencia activa";
          opacityactive = 92;
          opacityactiverule = 2;
          wmclass = "dolphin|systemsettings|kate|obsidian|code";
          wmclasscomplete = false;
          wmclassmatch = 3;
        };
      };
    };
  };
}
