{ pkgs, ... }:
let
  dot = ../dotfiles;
in
{
  # ── Editor predeterminado: VS Code ───────────────────────
  home.sessionVariables = {
    EDITOR = "code --wait";
    VISUAL = "code --wait";
    SUDO_EDITOR = "code --wait";
  };
  # también para las apps lanzadas desde el escritorio
  systemd.user.sessionVariables = {
    EDITOR = "code --wait";
    VISUAL = "code --wait";
    SUDO_EDITOR = "code --wait";
  };

  # ── bash ─────────────────────────────────────────────────
  programs.bash = {
    enable = true;
    initExtra = ''
      # zoxide: 'z carpeta' para saltar a directorios
      command -v zoxide >/dev/null && eval "$(zoxide init bash)"

      # Mostrar fetch al abrir la terminal (solo si hay una terminal real)
      if [ -t 1 ] && command -v fetch >/dev/null; then
          fetch
      fi
    '';
  };

  # ── kitty (terminal predeterminado) ──────────────────────
  xdg.configFile."kitty/kitty.conf".source = "${dot}/kitty/kitty.conf";
  xdg.configFile."xdg-terminals.list".text = "kitty.desktop\n";
  xdg.configFile."kde-xdg-terminals.list".text = "kitty.desktop\n";

  # ── btop ─────────────────────────────────────────────────
  programs.btop = {
    enable = true;
    settings = {
      color_theme = "mono-nix";
      theme_background = false;
      rounded_corners = false;
    };
  };
  xdg.configFile."btop/themes/mono-nix.theme".source = "${dot}/btop/mono-nix.theme";

  # ── fastfetch ────────────────────────────────────────────
  xdg.configFile."fastfetch/config.jsonc".source = "${dot}/fastfetch/config.jsonc";

  # ── Asociaciones de archivos ─────────────────────────────
  # Los archivos de texto se abren con VS Code al hacer doble clic. Para usar
  # vim en su lugar, pon "vim" arriba y "vim.desktop" aquí.
  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      let
        editor = "code.desktop";
        firefox = "firefox.desktop";
        textTypes = [
          "text/plain" "text/markdown" "text/x-markdown" "text/x-log" "text/x-readme"
          "text/x-csrc" "text/x-chdr" "text/x-c++src" "text/x-c++hdr"
          "text/x-python" "text/x-python3" "text/x-script.python"
          "text/x-shellscript" "application/x-shellscript" "text/x-sh"
          "text/x-nix" "text/rust" "text/x-rust" "text/x-go" "text/x-java" "text/x-lua"
          "text/x-makefile" "text/x-cmake" "text/css" "text/javascript" "application/javascript"
          "application/json" "application/x-yaml" "text/x-yaml" "application/yaml"
          "application/toml" "text/x-toml" "application/xml" "text/xml" "text/x-tex"
          "text/x-diff" "text/x-patch" "application/x-desktop" "text/x-ini"
          "application/x-wine-extension-ini" "text/csv" "text/x-gitignore"
        ];
      in
      (builtins.listToAttrs (map (t: { name = t; value = editor; }) textTypes))
      // {
        "text/html" = firefox;
        "x-scheme-handler/http" = firefox;
        "x-scheme-handler/https" = firefox;
      };
  };

  # ── Abrir la configuración del sistema en VS Code ────────
  # Abre ~/mono-nix (o /etc/nixos si instalaste desde la ISO). Las acciones
  # habituales (aplicar cambios, actualizar, liberar espacio, guardar en git)
  # están en .vscode/tasks.json: Ctrl+Shift+B o «Tasks: Run Task».
  xdg.desktopEntries.nixos-config = {
    name = "Configuración de NixOS";
    genericName = "Editar la configuración del sistema";
    exec = toString (pkgs.writeShellScript "open-nixos-config" ''
      if [ -d "$HOME/mono-nix" ]; then dir="$HOME/mono-nix"; else dir=/etc/nixos; fi
      exec code "$dir"
    '');
    icon = "nix-snowflake";
    categories = [ "Settings" "Development" ];
    settings = {
      Keywords = "nixos;config;configuracion;configuration;system;sistema;vscode;rebuild;";
    };
  };
}
