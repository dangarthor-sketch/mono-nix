# niri (compositor) + Quickshell (barra, dock y lanzador) con el rice Mono Nix.
{ config, pkgs, lib, user, inputs, osConfig, ... }:
let
  dot = ../dotfiles;
  wallpaper = "${dot}/wallpapers/wave-3840x2160.png";
  polkitAgent = "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1";
  font = "JetBrainsMono Nerd Font";
  lockWallpaper = "${dot}/wallpapers/wave-lock-3840x2160.png";
  swaylock = "${config.programs.swaylock.package}/bin/swaylock";

  # Capturas: en la carpeta de imágenes con el nombre que le da xdg-user-dirs
  # según el idioma del sistema (~/Imágenes/Capturas o ~/Pictures/Screenshots)
  spanish = lib.hasPrefix "es" osConfig.i18n.defaultLocale;
  screenshotDir = if spanish then "~/Imágenes/Capturas" else "~/Pictures/Screenshots";
  recordDir = if spanish then "$HOME/Vídeos/Grabaciones" else "$HOME/Videos/Recordings";
  tr = es: en: if spanish then es else en;

  # Salvapantallas: el logo de NixOS girando en 3D con `fetch`, solo el logo,
  # centrado. fetch solo lee ~/.config/fetch/config, así que se le da un HOME
  # propio con esta config para no tocar la del fetch normal de la terminal.
  fetchPkg = inputs.fetch.packages.${pkgs.stdenv.hostPlatform.system}.default;
  screensaverHome = pkgs.writeTextDir ".config/fetch/config" ''
    v_alignment=center
    h_alignment=center
    spin=xy
    speed=0.6
    shading_mode=sextants
    light=top-left
  '';

  # Paleta Mono Nix
  bg = "0a0a0a";
  fg = "ebebeb";
  dim = "8c8c8c";
  nix = "7ebae4";     # azul Nix claro
  nixDark = "5277c3"; # azul Nix oscuro
in
{
  # ── Quickshell ───────────────────────────────────────────
  # Copia en el store: funciona esté donde esté el repo (~/mono-nix, /etc/nixos…).
  # Para editar en vivo sin reconstruir, cámbialo por un enlace a tu copia:
  #   config.lib.file.mkOutOfStoreSymlink "/home/${user}/mono-nix/dotfiles/quickshell";
  xdg.configFile."quickshell".source = ../dotfiles/quickshell;

  # ── niri ─────────────────────────────────────────────────
  xdg.configFile."niri/config.kdl".text = ''
    // Mono Nix · niri. Generado desde home/niri.nix (repo mono-nix)
    // Atajos: Super+K muestra la chuleta.

    input {
        keyboard {
            xkb {
                layout "es"
            }
            numlock
        }
        touchpad {
            tap
            natural-scroll
            dwt
        }
        warp-mouse-to-focus
        // La ventana activa es la que tiene el ratón encima (sin desplazar la
        // vista si la ventana solo se ve en parte)
        focus-follows-mouse max-scroll-amount="0%"
    }

    layout {
        gaps 10
        center-focused-column "never"
        background-color "transparent"

        preset-column-widths {
            proportion 0.33333
            proportion 0.5
            proportion 0.66667
            proportion 1.0
        }
        default-column-width { proportion 1.0; }

        focus-ring { off; }
        border { off; }

        shadow {
            on
            softness 30
            spread 4
            offset x=0 y=6
            color "#00000088"
        }

        tab-indicator {
            active-color "#${nix}"
            inactive-color "#3a3a3a"
        }
    }

    overview {
        backdrop-color "#${bg}"
    }

    prefer-no-csd
    screenshot-path "${screenshotDir}/%Y-%m-%d_%H-%M-%S.png"
    hotkey-overlay { skip-at-startup; }

    environment {
        // Apps Qt/KDE con el tema MonoNix y el menú "Abrir con" de Dolphin
        QT_QPA_PLATFORMTHEME "kde"
        XDG_MENU_PREFIX "plasma-"
    }

    spawn-at-startup "mono-wallpaper"
    // «Imagen del día» (la de la nueva pestaña de Firefox) para Ajustes → Fondos
    spawn-at-startup "mono-potd"
    spawn-at-startup "quickshell"
    spawn-at-startup "mako"
    spawn-at-startup "${polkitAgent}"
    // Apagar la pantalla tras 15 min sin usar (o lo elegido en Ajustes)
    spawn-at-startup "mono-idle"
    // Buscar actualizaciones en cuanto haya internet (ventana en el último escritorio)
    spawn-at-startup "mono-updates-window"
    // Historial del portapapeles (panel Herramientas, Super+Ctrl+V)
    spawn-at-startup "wl-paste" "--watch" "cliphist" "-max-items" "200" "store"

    // El fondo también se ve detrás de los escritorios en la vista general
    layer-rule {
        match namespace="^wallpaper$"
        place-within-backdrop true
    }

    // El dock no lleva desenfoque de niri: niri difumina toda su ventana (que
    // es más grande que el dock para que pueda deslizarse con fluidez) y
    // quedaba un rectángulo borroso con el dock escondido.

    // Esquinas redondeadas para todas las ventanas
    window-rule {
        geometry-corner-radius 10
        clip-to-geometry true
    }
    // Ventanas inactivas algo transparentes
    window-rule {
        match is-active=false
        opacity 0.88
    }
    // Dolphin, Ajustes, Kate y Obsidian al 92 % aun estando activas
    window-rule {
        match is-active=true app-id=r#"^(org\.kde\.dolphin|systemsettings|org\.kde\.kate|obsidian)$"#
        opacity 0.92
    }
    // VS Code casi opaco: 97 % activo, 95 % inactivo
    window-rule {
        match is-active=true app-id=r#"^(code|Code)$"#
        opacity 0.97
    }
    window-rule {
        match is-active=false app-id=r#"^(code|Code)$"#
        opacity 0.95
    }
    // Salvapantallas (mono-screensaver): pantalla completa y opaco
    window-rule {
        match app-id="mono-screensaver"
        open-fullscreen true
        opacity 1.0
    }
    // Búsqueda de actualizaciones al entrar: en el último escritorio, sin quitar el foco
    window-rule {
        match app-id="^mono-updates$"
        open-on-workspace "4"
        open-focused false
    }
    // Diálogos pequeños flotantes
    window-rule {
        match app-id=r#"^(org\.kde\.kcalc|org\.kde\.polkit-kde-authentication-agent-1|pavucontrol)$"#
        open-floating true
    }

    workspace "1"
    workspace "2"
    workspace "3"
    workspace "4"

    binds {
        Mod+K hotkey-overlay-title="Mostrar atajos de teclado" { show-hotkey-overlay; }

        // Programas
        Mod+Return hotkey-overlay-title="Terminal (kitty)" { spawn "kitty"; }
        Ctrl+Alt+T { spawn "kitty"; }
        Mod+Space hotkey-overlay-title="Lanzador de apps" { spawn "qs" "ipc" "call" "launcher" "toggle"; }
        Mod+D { spawn "qs" "ipc" "call" "launcher" "toggle"; }
        // Toque corto de Super (keyd lo convierte en F13; xkb la llama XF86Tools)
        XF86Tools hotkey-overlay-title="Menú de inicio (toque de Super)" { spawn "qs" "ipc" "call" "launcher" "toggle"; }
        F13 { spawn "qs" "ipc" "call" "launcher" "toggle"; }
        // F14 (XF86Launch5): cerrar sesión
        XF86Launch5 hotkey-overlay-title="Cerrar sesión" { quit; }
        F14 { quit; }
        Mod+Shift+D hotkey-overlay-title="Lanzador en lista (fuzzel)" { spawn "fuzzel"; }
        Mod+E hotkey-overlay-title="Archivos (Dolphin)" { spawn "dolphin"; }
        Mod+B hotkey-overlay-title="Navegador (Firefox)" { spawn "firefox"; }

        // Ventanas
        Mod+Q repeat=false { close-window; }
        Mod+W repeat=false { toggle-overview; }
        Mod+O repeat=false { toggle-overview; }

        Mod+Left  { focus-column-left; }
        Mod+Right { focus-column-right; }
        Mod+Up    { focus-window-or-workspace-up; }
        Mod+Down  { focus-window-or-workspace-down; }
        Mod+H     { focus-column-left; }
        Mod+L     { focus-column-right; }
        Mod+J     { focus-window-or-workspace-down; }

        Mod+Ctrl+Left  { move-column-left; }
        Mod+Ctrl+Right { move-column-right; }
        Mod+Ctrl+Up    { move-window-up-or-to-workspace-up; }
        Mod+Ctrl+Down  { move-window-down-or-to-workspace-down; }
        Mod+Ctrl+H     { move-column-left; }
        Mod+Ctrl+L     { move-column-right; }
        Mod+Ctrl+K     { move-window-up-or-to-workspace-up; }
        Mod+Ctrl+J     { move-window-down-or-to-workspace-down; }

        Mod+Home      { focus-column-first; }
        Mod+End       { focus-column-last; }
        Mod+Ctrl+Home { move-column-to-first; }
        Mod+Ctrl+End  { move-column-to-last; }

        Mod+Comma  { consume-or-expel-window-left; }
        Mod+Period { consume-or-expel-window-right; }

        Mod+R       { switch-preset-column-width; }
        Mod+Shift+R { switch-preset-window-height; }
        Mod+F       { maximize-column; }
        Mod+Shift+F { fullscreen-window; }
        Mod+C       { center-column; }
        Mod+Minus   { set-column-width "-10%"; }
        Mod+Plus    { set-column-width "+10%"; }
        Mod+V       { toggle-window-floating; }
        Mod+Shift+V { switch-focus-between-floating-and-tiling; }
        Mod+T       { toggle-column-tabbed-display; }

        // Escritorios
        Mod+1 { focus-workspace 1; }
        Mod+2 { focus-workspace 2; }
        Mod+3 { focus-workspace 3; }
        Mod+4 { focus-workspace 4; }
        Mod+5 { focus-workspace 5; }
        Mod+Shift+1 { move-column-to-workspace 1; }
        Mod+Shift+2 { move-column-to-workspace 2; }
        Mod+Shift+3 { move-column-to-workspace 3; }
        Mod+Shift+4 { move-column-to-workspace 4; }
        Mod+Shift+5 { move-column-to-workspace 5; }
        Mod+Page_Down      { focus-workspace-down; }
        Mod+Page_Up        { focus-workspace-up; }
        Mod+Ctrl+Page_Down { move-column-to-workspace-down; }
        Mod+Ctrl+Page_Up   { move-column-to-workspace-up; }
        Mod+Tab            { focus-workspace-previous; }

        Mod+WheelScrollDown cooldown-ms=150 { focus-workspace-down; }
        Mod+WheelScrollUp   cooldown-ms=150 { focus-workspace-up; }
        Mod+Shift+WheelScrollDown { focus-column-right; }
        Mod+Shift+WheelScrollUp   { focus-column-left; }

        // Capturas (se guardan en ${screenshotDir} y se copian al portapapeles)
        Print      { screenshot; }
        Ctrl+Print { screenshot-screen; }
        Alt+Print  { screenshot-window; }
        Mod+Shift+S hotkey-overlay-title="Captura de una zona" { screenshot; }
        // Grabar la pantalla (otra vez el mismo atajo = detener)
        Shift+Print      hotkey-overlay-title="Grabar una zona (repetir = detener)" { spawn "mono-record" "region"; }
        Ctrl+Shift+Print hotkey-overlay-title="Grabar la pantalla (repetir = detener)" { spawn "mono-record" "screen"; }
        Mod+Shift+C hotkey-overlay-title="Selector de color (copia el código)" { spawn "mono-pick-color"; }
        // Panel de herramientas: capturas, grabación, color y portapapeles
        Mod+Ctrl+V hotkey-overlay-title="Herramientas y portapapeles" { spawn "qs" "ipc" "call" "panel" "open" "tools"; }

        // Teclas multimedia / brillo
        XF86AudioRaiseVolume allow-when-locked=true { spawn "wpctl" "set-volume" "-l" "1.0" "@DEFAULT_AUDIO_SINK@" "5%+"; }
        XF86AudioLowerVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"; }
        XF86AudioMute        allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
        XF86AudioPlay        allow-when-locked=true { spawn "playerctl" "play-pause"; }
        XF86AudioNext        allow-when-locked=true { spawn "playerctl" "next"; }
        XF86AudioPrev        allow-when-locked=true { spawn "playerctl" "previous"; }
        XF86MonBrightnessUp   allow-when-locked=true { spawn "brightnessctl" "set" "5%+"; }
        XF86MonBrightnessDown allow-when-locked=true { spawn "brightnessctl" "set" "5%-"; }

        // Sistema
        Mod+Alt+L hotkey-overlay-title="Bloquear la pantalla" { spawn "${swaylock}" "-f"; }
        Mod+Escape allow-inhibiting=false { toggle-keyboard-shortcuts-inhibit; }
        Mod+Shift+P { power-off-monitors; }
        Mod+Shift+E { quit; }
        Ctrl+Alt+Delete { quit; }
    }

    // Lo que se cambie en el panel "Ajustes" del lanzador (Quickshell) se
    // guarda en mono-settings.kdl y manda sobre lo de arriba. Si no existe,
    // niri sigue igual ("optional"). Borrarlo = volver a lo de este archivo.
    include optional=true "mono-settings.kdl"
  '';

  # Fondo y apagado de pantalla: los elige el panel "Ajustes" del lanzador
  # (archivos en ~/.config/mono-nix). Sin elegir nada, valen los de aquí.
  xdg.configFile."mono-nix/default-wallpaper".text = "${wallpaper}\n";
  home.packages = [
    # Grabar la pantalla: `mono-record region|screen` empieza; volver a
    # llamarlo (o `mono-record stop`, o el botón rojo de la barra) la detiene.
    (pkgs.writeShellScriptBin "mono-record" ''
      pidf="''${XDG_RUNTIME_DIR:-/tmp}/mono-record.pid"
      ipc() { qs ipc call tools recording "$1" >/dev/null 2>&1; }
      if [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; then
        kill -INT "$(cat "$pidf")"; exit 0
      fi
      [ "''${1:-}" = stop ] && exit 0
      dir="${recordDir}"; mkdir -p "$dir"
      f="$dir/$(date +%Y-%m-%d_%H-%M-%S).mp4"
      if [ "''${1:-screen}" = region ]; then
        geo=$(${pkgs.slurp}/bin/slurp -d) || exit 0
        ${pkgs.wf-recorder}/bin/wf-recorder -g "$geo" -f "$f" >/dev/null 2>&1 &
      else
        out=$(niri msg -j focused-output | sed -n 's/.*"name":"\([^"]*\)".*/\1/p' | head -1)
        if [ -n "$out" ]; then ${pkgs.wf-recorder}/bin/wf-recorder -o "$out" -f "$f" >/dev/null 2>&1 &
        else ${pkgs.wf-recorder}/bin/wf-recorder -f "$f" >/dev/null 2>&1 &
        fi
      fi
      rec=$!
      echo "$rec" > "$pidf"; ipc 1
      wait "$rec"
      rm -f "$pidf"; ipc 0
      if [ -s "$f" ]; then
        act=$(${pkgs.libnotify}/bin/notify-send -a "${tr "Grabación" "Recording"}" -i video-x-generic \
          -A open="${tr "Ver" "Play"}" -A folder="${tr "Abrir carpeta" "Open folder"}" \
          "${tr "Grabación guardada" "Recording saved"}" "$(basename "$f")")
        case "$act" in
          open) xdg-open "$f" ;;
          folder) dolphin --select "$f" ;;
        esac
      fi
    '')
    # Buscar actualizaciones (sistema, kernel, git del repo, Flatpak) en una
    # ventana: al entrar en niri, en cuanto hay internet, en el último
    # escritorio (window-rule de arriba). `mono-updates-window now` la abre ya
    # en el escritorio actual (Ajustes → Sistema → Buscar actualizaciones).
    (pkgs.writeShellScriptBin "mono-updates-window" ''
      script="$HOME/.config/quickshell/scripts/mono-updates.sh"
      class=mono-updates
      if [ "''${1:-}" = now ]; then
        class=mono-updates-now
      else
        # Esperar a tener conexión (hasta 10 min); sin internet, nada
        ${pkgs.networkmanager}/bin/nm-online -q -t 600 >/dev/null 2>&1 || exit 0
        sleep 5
        # Sin token de activación: si no, kitty se pone delante y se salta
        # el open-focused false de la window-rule (no debe quitar el foco)
        unset XDG_ACTIVATION_TOKEN DESKTOP_STARTUP_ID
      fi
      pgrep -u "$USER" -f -- "--class mono-updates" >/dev/null && exit 0
      exec ${pkgs.kitty}/bin/kitty --class "$class" --title "${tr "Actualizaciones" "Updates"}" sh "$script"
    '')
    # Selector de color: clic en cualquier punto de la pantalla, copia #rrggbb
    (pkgs.writeShellScriptBin "mono-pick-color" ''
      out=$(niri msg pick-color 2>/dev/null) || exit 0
      hex=$(printf '%s\n' "$out" | grep -o '#[0-9A-Fa-f]\{6\}' | head -1)
      [ -n "$hex" ] || exit 0
      printf '%s' "$hex" | wl-copy
      ${pkgs.libnotify}/bin/notify-send -a "${tr "Selector de color" "Color picker"}" -i color-picker \
        "${tr "Color copiado" "Color copied"}: $hex"
    '')
    # Fondo: imagen con swaybg o vídeo/GIF animado con mpvpaper (sin sonido,
    # en bucle y en pausa mientras no se ve). Lo elige Ajustes o la barra.
    (pkgs.writeShellScriptBin "mono-wallpaper" ''
      f=$(cat "$HOME/.config/mono-nix/wallpaper" 2>/dev/null)
      [ -f "$f" ] || f="${wallpaper}"
      pkill -u "$USER" '^[.]?swaybg'     # en Nix el proceso se llama .swaybg-wrapped
      pkill -u "$USER" '^[.]?mpvpaper'   # y este .mpvpaper-wrapped
      case "$(printf '%s' "$f" | tr 'A-Z' 'a-z')" in
        *.mp4|*.webm|*.mkv|*.mov|*.avi|*.gif)
          exec ${pkgs.mpvpaper}/bin/mpvpaper -p -o "no-audio loop panscan=1.0 hwdec=auto" '*' "$f" ;;
        *)
          exec ${pkgs.swaybg}/bin/swaybg -m fill -i "$f" ;;
      esac
    '')
    # «Imagen del día» de Wikimedia Commons, la misma que pone la nueva pestaña
    # de Firefox (servidor Merino de Mozilla). Al entrar, en cuanto hay internet,
    # la baja a ~/.cache/mono-nix/potd/imagen-del-dia.jpg (sale en Ajustes →
    # Fondos) y luego mira cada hora si hay una nueva. Si es el fondo elegido,
    # lo recarga al cambiar.
    (pkgs.writeShellScriptBin "mono-potd" ''
      # Solo se lanza al entrar en la sesión: si queda uno de una sesión
      # anterior (sobrevive al cerrarla y se quedaba con el candado), se
      # cierra junto con su sleep, que hereda el candado.
      lock="''${XDG_RUNTIME_DIR:-/tmp}/mono-potd.lock"
      exec 9>>"$lock"
      if ! ${pkgs.util-linux}/bin/flock -n 9; then
        old=$(cat "$lock.pid" 2>/dev/null)
        [ -n "$old" ] && { pkill -P "$old"; kill "$old"; } 2>/dev/null
        ${pkgs.util-linux}/bin/flock -w 10 9 || exit 0
      fi
      echo $$ > "$lock.pid"
      dir="''${XDG_CACHE_HOME:-$HOME/.cache}/mono-nix/potd"
      target="$dir/imagen-del-dia.jpg"
      api="https://merino.services.mozilla.com/api/v1/rss/picture-of-the-day"
      mkdir -p "$dir"
      ${pkgs.networkmanager}/bin/nm-online -q -t 600 >/dev/null 2>&1
      while :; do
        json=$(${pkgs.curl}/bin/curl -fsSL -m 30 "$api" 2>/dev/null)
        date=$(printf '%s' "$json" | ${pkgs.jq}/bin/jq -r '.published_date // empty' 2>/dev/null)
        url=$(printf '%s' "$json" | ${pkgs.jq}/bin/jq -r '.high_res_image_url // .thumbnail_image_url // empty' 2>/dev/null)
        if [ -n "$date" ] && [ -n "$url" ] && { [ "$date" != "$(cat "$dir/date" 2>/dev/null)" ] || [ ! -s "$target" ]; }; then
          if ${pkgs.curl}/bin/curl -fsSL -m 120 -o "$dir/new.img" "$url" \
             && ${pkgs.imagemagick}/bin/magick "$dir/new.img" -quality 92 "$dir/new.jpg"; then
            mv -f "$dir/new.jpg" "$target"
            printf '%s' "$date" > "$dir/date"
            printf '%s' "$json" | ${pkgs.jq}/bin/jq -r '.description // .title // empty' > "$dir/info"
            [ -n "''${NIRI_SOCKET:-}" ] \
              && [ "$(cat "$HOME/.config/mono-nix/wallpaper" 2>/dev/null)" = "$target" ] \
              && setsid -f mono-wallpaper >/dev/null 2>&1
          fi
          rm -f "$dir/new.img" "$dir/new.jpg"
        fi
        sleep 3600
      done
    '')
    (pkgs.writeShellScriptBin "mono-idle" ''
      m=$(cat "$HOME/.config/mono-nix/idle-minutes" 2>/dev/null)
      case "$m" in ""|*[!0-9]*) m=15 ;; esac
      pkill -u "$USER" -f "bin/swayidle -w "   # solo el de inactividad, no el del salvapantallas
      if [ -n "$NIRI_SOCKET" ]; then
        # niri: se bloquea siempre al suspender (o al cerrar la tapa) y con
        # `loginctl lock-session`, aunque se haya elegido «Nunca» en Ajustes.
        lock="${swaylock} -f"
        if [ "$m" -eq 0 ]; then
          exec ${pkgs.swayidle}/bin/swayidle -w before-sleep "$lock" lock "$lock"
        fi
        # a los m minutos sale el salvapantallas; 5 minutos después se bloquea
        # y a los 10 se apaga la pantalla
        exec ${pkgs.swayidle}/bin/swayidle -w \
          timeout $((m * 60)) "mono-screensaver &" \
          timeout $(((m + 5) * 60)) "$lock" \
          timeout $(((m + 10) * 60)) "niri msg action power-off-monitors" \
          before-sleep "$lock" lock "$lock"
      fi
    '')
    # Salvapantallas: `mono-screensaver`, el botón del lanzador (niri) o
    # «Salvapantallas» en el menú de apps.
    # Se cierra al mover el ratón o tocar una tecla.
    (pkgs.writeShellScriptBin "mono-screensaver" ''
      pgrep -u "$USER" -f -- '[-]-class mono-screensaver' >/dev/null && exit 0
      # fetch dibuja en un lienzo fijo de 60x36 celdas: para que el logo ocupe
      # casi todo el alto, ya a pantalla completa se ajusta la letra hasta
      # tener unas 33 filas (las filas van a la inversa del tamaño de letra).
      ${pkgs.kitty}/bin/kitty --class mono-screensaver --title "Salvapantallas" --start-as=fullscreen \
        -o background=#000000 -o background_opacity=1 -o window_padding_width=0 \
        -o font_size=14 -o allow_remote_control=yes -o confirm_os_window_close=0 \
        -o cursor_blink_interval=0 \
        ${pkgs.bash}/bin/bash -c '
          printf "\033[?25l"
          sleep 0.4   # que kitty termine de ponerse a pantalla completa
          rows=$(${pkgs.ncurses}/bin/tput lines)
          fs=$(${pkgs.gawk}/bin/awk -v r="$rows" "BEGIN{printf \"%.1f\", 14 * r / 33}")
          ${pkgs.kitty}/bin/kitten @ set-font-size "$fs" >/dev/null 2>&1
          sleep 0.2
          HOME=${screensaverHome} exec ${fetchPkg}/bin/fetch -l NixOS --no-info --size 1.5
        ' &
      kpid=$!
      # Se quita al mover el ratón o tocar una tecla: un swayidle propio espera
      # a 1 s sin actividad (para no saltar con el propio clic que lo lanzó) y,
      # en cuanto vuelve a haber actividad, cierra la ventana.
      ${pkgs.swayidle}/bin/swayidle timeout 1 true resume "kill $kpid" &
      spid=$!
      wait "$kpid"
      kill "$spid" 2>/dev/null
    '')
  ];

  # ── Pantalla de bloqueo: swaylock ────────────────────────
  # La lanzan mono-idle (inactividad, suspender, cerrar la tapa), Super+Alt+L
  # y el botón «Bloquear» del lanzador. La contraseña es la de tu usuario.
  programs.swaylock = {
    enable = true;
    settings = {
      image = lockWallpaper;
      scaling = "fill";
      color = bg;
      font = font;
      font-size = 18;
      indicator-radius = 90;
      indicator-thickness = 6;
      show-failed-attempts = true;
      ignore-empty-password = true;
      inside-color = "${bg}cc";
      inside-clear-color = "${bg}cc";
      inside-ver-color = "${bg}cc";
      inside-wrong-color = "${bg}cc";
      ring-color = "${dim}88";
      ring-clear-color = "${dim}";
      ring-ver-color = "${nix}";
      ring-wrong-color = "ff3b30";
      key-hl-color = "${nix}";
      bs-hl-color = "${nixDark}";
      line-color = "00000000";
      line-clear-color = "00000000";
      line-ver-color = "00000000";
      line-wrong-color = "00000000";
      separator-color = "00000000";
      text-color = fg;
      text-clear-color = fg;
      text-ver-color = fg;
      text-wrong-color = "ff3b30";
    };
  };

  # ── Tema de las apps Qt/KDE (Dolphin, Kate, Ajustes…) ────
  # Sin Plasma nadie escribe ~/.config/kdeglobals: en cada reconstrucción se le
  # ponen los colores MonoNix, los iconos Breeze oscuros y kitty de terminal
  # (lo demás que tenga el archivo se respeta).
  xdg.dataFile."color-schemes/MonoNix.colors".source = "${dot}/color-schemes/MonoNix.colors";
  home.activation.monoQtTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    kg="$HOME/.config/kdeglobals"
    scheme="${dot}/color-schemes/MonoNix.colors"
    mkdir -p "$HOME/.config"
    touch "$kg"
    tmp=$(mktemp)
    # quitar los colores que hubiera y añadir los de MonoNix
    ${pkgs.gawk}/bin/awk '/^\[/ { skip = ($0 ~ /^\[(Colors|ColorEffects)[:\]]/ || $0 == "[WM]") } !skip' "$kg" > "$tmp"
    ${pkgs.gawk}/bin/awk '/^\[/ { keep = ($0 ~ /^\[Colors:/ || $0 == "[WM]") } keep' "$scheme" >> "$tmp"
    run cp "$tmp" "$kg"
    rm -f "$tmp"
    w="${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file kdeglobals"
    run $w --group General --key ColorScheme MonoNix
    run $w --group General --key TerminalApplication kitty
    run $w --group General --key TerminalService kitty.desktop
    run $w --group General --key BrowserApplication firefox.desktop
    run $w --group General --key fixed "JetBrainsMono Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    run $w --group Icons --key Theme breeze-dark
    run $w --group KDE --key contrast 4
  '';

  # ── Tema de las apps GTK (Firefox, Mission Center, pavucontrol…) ──
  # Breeze oscuro, a juego con las apps Qt; antes lo escribía Plasma.
  gtk = {
    enable = true;
    theme = { name = "Breeze-Dark"; package = pkgs.kdePackages.breeze-gtk; };
    iconTheme = { name = "breeze-dark"; package = pkgs.kdePackages.breeze-icons; };
    cursorTheme = { name = "breeze_cursors"; package = pkgs.kdePackages.breeze; size = 24; };
    gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4.theme = null;   # GTK 4 usa libadwaita en oscuro (color-scheme de abajo)
  };
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
  home.pointerCursor = {
    name = "breeze_cursors";
    package = pkgs.kdePackages.breeze;
    size = 24;
    enable = true;
    gtk.enable = true;
  };

  # Entradas del menú de apps (lanzador de Quickshell y fuzzel)
  xdg.desktopEntries.mono-updates = {
    name = tr "Buscar actualizaciones" "Check for updates";
    comment = tr "Sistema, kernel, git del repo y Flatpak" "System, kernel, repo git and Flatpak";
    exec = "mono-updates-window now";
    icon = "system-software-update";
    categories = [ "System" ];
    settings.Keywords = "update;updates;actualizar;actualizaciones;nixos;flatpak;";
  };
  xdg.desktopEntries.mono-screensaver = {
    name = "Salvapantallas";
    genericName = "Logo de NixOS girando en 3D";
    comment = "Se quita al mover el ratón o tocar una tecla";
    exec = "mono-screensaver";
    icon = "nix-snowflake";
    categories = [ "Utility" ];
    settings.Keywords = "screensaver;salvapantallas;nixos;fetch;";
  };

  # ── Lanzador: fuzzel ─────────────────────────────────────
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        font = "${font}:size=11";
        terminal = "kitty";
        icon-theme = "breeze-dark";
        prompt = "\"  \"";
        lines = 10;
        width = 40;
        horizontal-pad = 20;
        vertical-pad = 14;
        inner-pad = 8;
      };
      colors = {
        background = "${bg}ee";
        text = "${fg}ff";
        prompt = "${nix}ff";
        input = "${fg}ff";
        placeholder = "${dim}ff";
        match = "${nix}ff";
        selection = "${fg}ff";
        selection-text = "${bg}ff";
        selection-match = "${nixDark}ff";
        border = "${nix}ff";
      };
      border = { width = 2; radius = 12; };
    };
  };

  # ── Notificaciones: mako ─────────────────────────────────
  services.mako = {
    enable = true;
    settings = {
      font = "${font} 10";
      background-color = "#${bg}ee";
      text-color = "#${fg}";
      border-color = "#${nix}";
      progress-color = "over #${nixDark}";
      border-size = 2;
      border-radius = 12;
      padding = "12";
      margin = "10";
      width = 360;
      max-icon-size = 48;
      default-timeout = 6000;
      anchor = "top-right";
      # Ajustes → Notificaciones → No molestar (makoctl mode -t do-not-disturb)
      "mode=do-not-disturb" = {
        invisible = 1;
      };
      "urgency=critical" = {
        invisible = 0;   # las críticas se ven aunque esté en No molestar
        border-color = "#ff3b30";
        default-timeout = 0;
      };
    };
  };
}
