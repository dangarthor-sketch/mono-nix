# MARCADOR: sustitúyelo por el hardware-configuration.nix real del equipo:
#   nixos-generate-config --show-hardware-config > hosts/gigabyte-a16/hardware-configuration.nix
# Mientras siga este archivo, la compilación se detiene con un aviso para no
# arrancar con discos/módulos incorrectos.
{ ... }:
{
  assertions = [{
    assertion = false;
    message = "hosts/gigabyte-a16/hardware-configuration.nix es un marcador: genera el real con 'nixos-generate-config --show-hardware-config > hosts/gigabyte-a16/hardware-configuration.nix'";
  }];
  nixpkgs.hostPlatform = "x86_64-linux";
  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
}
