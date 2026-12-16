# MARCADOR: sustitúyelo por el hardware-configuration.nix real del equipo:
#   nixos-generate-config --show-hardware-config > hosts/escritorio/hardware-configuration.nix
# Mientras siga este archivo, la configuración se construye (para poder
# comprobarla con `nix flake check`) pero avisa, y NO se deja aplicar ni
# instalar (nixos-rebuild switch/boot, nixos-install) para no arrancar con
# discos/módulos incorrectos.
{ ... }:
{
  warnings = [ "hosts/escritorio/hardware-configuration.nix es un marcador: genera el real con 'nixos-generate-config --show-hardware-config > hosts/escritorio/hardware-configuration.nix'" ];
  system.preSwitchChecks.monoHardwareMarcador = ''
    echo "hosts/escritorio/hardware-configuration.nix es un marcador: genera el real con 'nixos-generate-config --show-hardware-config > hosts/escritorio/hardware-configuration.nix'"
    exit 1
  '';
  nixpkgs.hostPlatform = "x86_64-linux";
  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
}
