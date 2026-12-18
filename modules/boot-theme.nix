# Mono Nix fuera del escritorio: GRUB (arranque) y SDDM (inicio de sesión).
# Los dos comparten el arte de scripts/gen_boot.py (copo de NixOS en cristal).
# La pantalla de bloqueo se configura en home/kde.nix (kscreenlocker).
{ pkgs, ... }:
let
  dot = ../dotfiles;
  jbm = "${pkgs.nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono";

  sddmTheme = pkgs.runCommand "sddm-theme-mono-nix" { } ''
    mkdir -p $out/share/sddm/themes
    cp -r ${dot}/sddm-theme $out/share/sddm/themes/mono-nix
  '';

  # Tema de GRUB: theme.txt + imágenes de dotfiles/grub-theme y las fuentes
  # JetBrains Mono convertidas a .pf2 (solo los glifos que se usan, carga rápida).
  grubTheme = pkgs.runCommand "grub-theme-mononix" { nativeBuildInputs = [ pkgs.grub2 ]; } ''
    mkdir -p $out
    cp -r ${dot}/grub-theme/* $out/
    range="0x20-0x7E,0xA0-0x17F,0x2190-0x21FF,0x23CE-0x23CE"
    mk() { grub-mkfont -r "$range" -n "JetBrainsMono-$1" -s $2 -o $out/jbm-$1-$2.pf2 "${jbm}/JetBrainsMonoNerdFontMono-$1.ttf"; }
    mk Regular 16
    mk Regular 20
    mk Bold 20
    mk ExtraBold 40
  '';
in
{
  # ── GRUB (sustituye a systemd-boot) ──────────────────────
  boot.loader.systemd-boot.enable = false;
  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    device = "nodev";              # EFI: no se instala en el MBR
    configurationLimit = 10;       # generaciones visibles en el menú
    gfxmodeEfi = "1920x1080";
    theme = grubTheme;
    splashImage = null;
  };
  boot.loader.timeout = 5;

  # ── SDDM: tema propio «mono-nix» (dotfiles/sddm-theme, QML de Qt 6) ──
  # Mismo fondo que GRUB y tarjeta de cristal con reloj, usuario, contraseña y
  # sesión. Para probarlo sin cerrar sesión:
  #   sddm-greeter-qt6 --test-mode --theme dotfiles/sddm-theme   (desde la raíz del repo)
  services.displayManager.sddm.theme = "mono-nix";
  services.displayManager.sddm.settings.Theme = {
    Font = "JetBrainsMono Nerd Font,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
    CursorTheme = "breeze_cursors";
  };
  environment.systemPackages = [ sddmTheme ];
}
