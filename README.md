# Mono Nix 🖤 — Escritorio NixOS minimalista en blanco y negro

Configuración de NixOS 26.11 declarada entera en un flake: sesión **niri + Quickshell** (barra, dock, lanzador, panel de wifi/Bluetooth/volumen) con el tema **Mono Nix** (negro/blanco + azul Nix), y **KDE Plasma 6** de respaldo en SDDM.

Pensada para un **PC de escritorio con teclado normal**: F1–F12 funcionan como siempre y un toque corto de Super abre el menú de inicio.

El flake lo declara todo (GRUB con tema, SDDM, niri, Quickshell, Plasma, sonido PipeWire, NetworkManager, Bluetooth, fuentes, aplicaciones), así que **se instala desde cero sin escritorio ni gestor de ventanas**: solo necesitas una consola.

```
flake.nix                    entradas (nixpkgs fijado, home-manager, plasma-manager, fetch), usuario y hosts
modules/common.nix           paquetes, idioma, sonido, usuario, Nix, fuentes…
modules/niri.nix             sesión niri + Quickshell y los servicios que usa la barra
modules/boot-theme.nix       GRUB con tema Mono Nix y fondo/fuente de SDDM
hosts/escritorio/            configuración del equipo + hardware-configuration.nix (marcador)
home/                        home-manager: shell, niri, KDE
dotfiles/                    Quickshell, tema, colores, fondos, Konsole, kitty, btop…
scripts/                     generadores del fondo y del tema
```

Requisitos: PC x86_64 con **UEFI**. Idioma, zona horaria y teclado vienen en español (`es_ES`, `Europe/Madrid`, `es`/`cat`): cámbialos en `modules/common.nix` si quieres otros.

## Antes de nada: elige tu usuario
En `flake.nix` cambia `user = "usuario";` por tu nombre de usuario (en minúsculas, sin espacios). Ese usuario se crea solo.

---

## Opción A — Instalación nueva desde la ISO mínima (sin escritorio)

1. Arranca la **ISO mínima** de NixOS en modo UEFI. Conéctate a internet: por cable funciona solo; para wifi usa `sudo systemctl start wpa_supplicant` + `wpa_cli` (o `nmtui` si tu ISO lo trae).
2. Particiona y monta en `/mnt` (ejemplo para un disco `/dev/sda` entero; **borra el disco**, revisa el nombre con `lsblk`):
   ```sh
   sudo -i
   parted /dev/sda -- mklabel gpt
   parted /dev/sda -- mkpart ESP fat32 1MiB 1GiB
   parted /dev/sda -- set 1 esp on
   parted /dev/sda -- mkpart root ext4 1GiB 100%
   mkfs.fat -F 32 -n boot /dev/sda1
   mkfs.ext4 -L nixos /dev/sda2
   mount /dev/disk/by-label/nixos /mnt
   mkdir -p /mnt/boot && mount -o umask=077 /dev/disk/by-label/boot /mnt/boot
   ```
3. Descarga el repo y genera el hardware de tu equipo:
   ```sh
   nix-shell -p git
   git clone https://github.com/dangarthor-sketch/mono-nix /mnt/etc/nixos
   cd /mnt/etc/nixos
   nixos-generate-config --root /mnt --show-hardware-config > hosts/escritorio/hardware-configuration.nix
   vim flake.nix            # cambia user = "usuario"; (o usa nano)
   git add -A
   ```
4. Instala (te pedirá la contraseña de root al final):
   ```sh
   NIX_CONFIG="experimental-features = nix-command flakes" nixos-install --flake /mnt/etc/nixos#escritorio
   ```
5. Pon contraseña a tu usuario y reinicia:
   ```sh
   nixos-enter --root /mnt -c 'passwd TU_USUARIO'
   reboot
   ```
6. Aparece GRUB con el tema y SDDM con la sesión **niri** (Plasma también en la lista). Después mueve el repo a tu carpeta si quieres: `sudo cp -r /etc/nixos ~/mono-nix && sudo chown -R $USER: ~/mono-nix`.

## Opción B — Sobre un NixOS ya instalado sin entorno gráfico

1. Entra en la consola con tu usuario (que tenga `sudo`). Conéctate a internet (`nmtui` si tienes NetworkManager, o cable).
2. Descarga el repo (en un NixOS mínimo no hay git ni flakes todavía):
   ```sh
   nix-shell -p git
   git clone https://github.com/dangarthor-sketch/mono-nix ~/mono-nix && cd ~/mono-nix
   ```
3. Pon tu usuario en `flake.nix` (**el mismo que ya usas**, para no perder tu cuenta) y genera el hardware:
   ```sh
   nano flake.nix           # user = "tu_usuario";
   nixos-generate-config --show-hardware-config > hosts/escritorio/hardware-configuration.nix
   git add -A
   ```
4. Primera reconstrucción, activando flakes solo para este comando (después ya quedan activados):
   ```sh
   sudo env NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --flake .#escritorio
   ```
5. `reboot` y entra desde SDDM.

> El `hardware-configuration.nix` es específico de cada máquina (discos, módulos): genera siempre el tuyo. Mientras quede el marcador del repo, la compilación se para con un aviso.
> Los flakes solo ven archivos añadidos a git: haz `git add` de lo nuevo antes de reconstruir.

## Atajos principales (niri)
- `Super` (toque) / `Super+Espacio`: lanzador · `Super+Enter`: terminal (kitty) · `Super+E`: archivos · `Super+B`: navegador · `Super+Q`: cerrar ventana
- `Super+K`: ver todos los atajos · `Super+Shift+E`: cerrar sesión

## Mantenimiento
- Actualizar todo: `nix flake update && sudo nixos-rebuild switch --flake .#escritorio`
- Probar sin activar: `nixos-rebuild build --flake .#escritorio`
- Volver a la generación anterior: `sudo nixos-rebuild switch --rollback`
- Los flakes solo ven archivos añadidos a git: haz `git add` de lo nuevo antes de reconstruir.

## Regenerar el tema
```sh
python3 scripts/gen_wave.py            # fondo  → copiar a dotfiles/wallpapers/
python3 scripts/gen_lock.py            # fondo de bloqueo/SDDM e imágenes de GRUB (escribe en dotfiles/)
python3 scripts/gen_panel_theme.py 14  # radio del dock → copiar ~/.local/share/plasma/desktoptheme/mononix a dotfiles/plasma-theme/
```
