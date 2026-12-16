# PC de escritorio con teclado normal (genérico, para instalar en otro equipo).
# Teclado normal: SIN remapeo de la fila F1–F12, así que las teclas de
# función funcionan como F1–F12 de verdad y las multimedia como multimedia.
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common.nix
  ];

  networking.hostName = "escritorio";

  # keyd solo para el toque de Super: toque corto (<250 ms, sin otra tecla) = F13
  # → menú de inicio en niri/KDE. Mantenida sigue siendo Super normal.
  # Se aplica a cualquier teclado conectado ("*"). F1–F12 no se tocan.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.leftmeta = "overloadt(meta, f13, 250)";
    };
  };

  # Gráfica: "auto" (solo Mesa) vale para AMD, Intel y máquinas virtuales.
  # Si el PC tiene una NVIDIA, cámbialo a "nvidia". Opciones en modules/gpu.nix.
  mono.gpu.driver = "auto";

  # Versión de NixOS con la que se instala este equipo. Si instalas otra
  # versión, pon aquí la que diga el configuration.nix que genera el instalador.
  system.stateVersion = "26.11";
}
