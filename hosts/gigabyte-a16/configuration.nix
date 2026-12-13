# Portátil GIGABYTE GAMING A16: Ryzen 7 260 (Radeon integrada) + RTX 5070.
# La Radeon mueve el escritorio; la RTX solo se enciende para juegos y apps
# lanzadas con `nvidia-offload` (en Steam: opciones de lanzamiento
# `nvidia-offload %command%`).
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common.nix
  ];

  networking.hostName = "gigabyte-a16";

  # Gráfica híbrida AMD + NVIDIA con PRIME offload (RTX 50 → módulos abiertos)
  mono.gpu = {
    driver = "amd-nvidia";
    # Rellena con la salida de:  lspci -D | grep -E 'VGA|3D|Display'
    # convirtiendo el bus de hexadecimal a decimal: 0000:65:00.0 → "PCI:101:0:0"
    prime.igpuBusId   = "";   # Radeon integrada, p. ej. "PCI:101:0:0"
    prime.nvidiaBusId = "";   # RTX 5070, p. ej. "PCI:1:0:0"
  };

  # Toque corto de Super = F13 (menú de inicio), igual que en el escritorio
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.leftmeta = "overloadt(meta, f13, 250)";
    };
  };

  # Pon la versión con la que instalaste NixOS en este portátil
  # (la que diga el /etc/nixos/configuration.nix generado por el instalador).
  system.stateVersion = "26.11";
}
