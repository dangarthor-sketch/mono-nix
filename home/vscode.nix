{ pkgs, lib, ... }:
let
  # Ajustes que se fuerzan en settings.json. Se fusionan con jq en cada
  # activación, así el archivo sigue siendo editable desde VS Code (si lo
  # gestionara home-manager sería un enlace de solo lectura).
  ajustes = {
    # ── Colores ───────────────────────────────────────────
    "workbench.colorTheme" = "Catppuccin Mocha";
    "workbench.iconTheme" = "catppuccin-mocha";
    "editor.bracketPairColorization.enabled" = true;
    "editor.guides.bracketPairs" = "active";
    "editor.semanticHighlighting.enabled" = true;
    "editor.cursorBlinking" = "phase";
    "editor.cursorSmoothCaretAnimation" = "on";
    "editor.wordWrap" = "on";
    "errorLens.gutterIconsEnabled" = true;

    # ── Nix: resaltado, autocompletado y formato ──────────
    "nix.enableLanguageServer" = true;
    "nix.serverPath" = "nixd";
    "nix.serverSettings".nixd.formatting.command = [ "nixfmt" ];
    "[nix]"."editor.tabSize" = 2;

    "git.confirmSync" = false;
  };
  ajustesJson = pkgs.writeText "vscode-ajustes.json" (builtins.toJSON ajustes);
in
{
  programs.vscode = {
    enable = true;
    # Versión FHS: las extensiones que traen binarios propios (Copilot, que
    # necesita OpenSSL 3, depuradores…) encuentran sus librerías en NixOS.
    package = pkgs.vscode.fhs;
    # Se pueden seguir instalando extensiones a mano desde VS Code.
    mutableExtensionsDir = true;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      jnoortheen.nix-ide # resaltado y servidor de lenguaje para .nix
      catppuccin.catppuccin-vsc # tema de colores
      catppuccin.catppuccin-vsc-icons # iconos de colores en el explorador
      oderwat.indent-rainbow # sangría coloreada por niveles
      usernamehw.errorlens # errores y avisos en la propia línea
    ];
  };

  # Servidor de lenguaje y formateador que usa nix-ide
  home.packages = [ pkgs.nixd pkgs.nixfmt ];

  home.activation.vscodeAjustes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.config/Code/User/settings.json"
    mkdir -p "$(dirname "$f")"
    [ -s "$f" ] || echo '{}' > "$f"
    if ${pkgs.jq}/bin/jq -s '.[0] * .[1]' "$f" ${ajustesJson} > "$f.tmp"; then
      mv "$f.tmp" "$f"
    else
      rm -f "$f.tmp"
      echo "vscode: settings.json no es JSON válido, no se toca" >&2
    fi
  '';
}
