# Mono Nix 🖤 — Escritorio NixOS minimalista en blanco y negro

**Español** · [English](README.en.md)

![Escritorio Mono Nix](screenshots/desktop.png)

<table>
<tr>
<td><img src="screenshots/launcher.png" alt="Lanzador de apps"><br><sub>Lanzador: saludo, favoritos, apps recientes y calculadora en el buscador</sub></td>
<td><img src="screenshots/settings.png" alt="Ajustes: Programas"><br><sub>Ajustes → Programas: cuánto ocupa cada uno y quitarlo</sub></td>
</tr>
<tr>
<td><img src="screenshots/storage.png" alt="Ajustes: Almacenamiento"><br><sub>Ajustes → Almacenamiento: qué ocupa cada carpeta</sub></td>
<td><img src="screenshots/wallpapers.png" alt="Fondos de pantalla"><br><sub>Botón junto al reloj: fondos de pantalla, también animados (vídeo/GIF)</sub></td>
</tr>
<tr>
<td><img src="screenshots/cpu.png" alt="Desplegable de CPU"><br><sub>CPU, RAM y disco en la barra: cada uno abre su desplegable con gráfica y procesos</sub></td>
<td><img src="screenshots/panel.png" alt="Menú de sonido de la barra"><br><sub>Menús de sonido, wifi y Bluetooth</sub></td>
</tr>
<tr>
<td><img src="screenshots/windows.png" alt="Ventanas en mosaico con niri"><br><sub>Ventanas en columnas con niri</sub></td>
<td><img src="screenshots/kde.png" alt="Escritorio KDE Plasma"><br><sub>Sesión KDE Plasma 6 con el tema Mono Nix: barra de tareas flotante abajo</sub></td>
</tr>
<tr>
<td><img src="screenshots/tools.png" alt="Herramientas de la barra"><br><sub>Herramientas: capturas, grabar la pantalla, selector de color e historial del portapapeles</sub></td>
<td><img src="screenshots/dock-menu.png" alt="Menú de clic derecho del dock"><br><sub>Clic derecho en el dock: fijar, ordenar, abrir al iniciar, mover a otro escritorio, cerrar</sub></td>
</tr>
<tr>
<td><img src="screenshots/appearance.png" alt="Ajustes: Apariencia"><br><sub>Ajustes → Apariencia: fondo, color de acento y tamaños</sub></td>
<td><img src="screenshots/dock-settings.png" alt="Ajustes: Dock e inicio"><br><sub>Ajustes → Dock e inicio: apps fijadas y apps al iniciar sesión</sub></td>
</tr>
<tr>
<td colspan="2"><img src="screenshots/screensaver.gif" alt="Salvapantallas: logo de NixOS girando en 3D"><br><sub>Salvapantallas: el logo de NixOS girando en 3D con <code>fetch</code> (<code>mono-screensaver</code>)</sub></td>
</tr>
</table>

Configuración de NixOS 26.11 declarada entera en un flake: sesión **niri + Quickshell** (barra, dock, lanzador, panel de wifi/Bluetooth/volumen) con el tema **Mono Nix** (negro/blanco + azul Nix), y **KDE Plasma 6** como segunda sesión y de respaldo en SDDM.

**¿niri o KDE?** Las dos sesiones vienen instaladas y se eligen en SDDM. **KDE Plasma** está pensado para el **PC de sobremesa** (pantalla grande, ratón, escritorio clásico) y **niri** para el **portátil** (ventanas en columnas, todo con el teclado, más ligero). Es solo una recomendación: usa la que te dé la gana, en el equipo que quieras. Además, Plasma hace de **sesión de respaldo**: si al tocar la configuración de niri o Quickshell algo se rompe (pasa a menudo al copiar dotfiles), entra con Plasma desde SDDM y arréglalo desde ahí.

La interfaz está en **español e inglés**: sigue el idioma del sistema y se puede elegir en **Ajustes → Sistema → Idioma de la interfaz**.

📖 **Documentación completa en la [wiki](https://github.com/dangarthor-sketch/mono-nix/wiki).**

Pensada para **teclados normales** (PC de sobremesa o portátil): F1–F12 funcionan como siempre y un toque corto de Super abre el menú de inicio.

El flake lo declara todo (GRUB con tema, SDDM, niri, Quickshell, Plasma, sonido PipeWire, NetworkManager, Bluetooth, fuentes, aplicaciones), así que **se instala desde cero sin escritorio ni gestor de ventanas**: solo necesitas una consola.

## ¿Qué opción es la mía?

| Tu situación | Sigue |
|---|---|
| Equipo vacío (o vas a borrar el disco) y arrancas la **ISO mínima** de NixOS | [Opción A](#opción-a--instalación-nueva-desde-la-iso-mínima-sin-escritorio) |
| Ya tienes **NixOS sin entorno gráfico**: instalado desde la ISO mínima, o con el instalador gráfico eligiendo *No desktop* | [Opción B](#opción-b--sobre-un-nixos-ya-instalado-sin-entorno-gráfico) |
| Ya tienes **NixOS con un escritorio** (GNOME, KDE, Xfce…), por ejemplo instalado con el instalador gráfico | [Opción C](#opción-c--sobre-un-nixos-ya-instalado-con-entorno-gráfico) |
| Ya tienes Mono Nix y quieres actualizarlo o deshacer un cambio | [Mantenimiento](#mantenimiento) |

En B y C el flake **sustituye por completo** tu `/etc/nixos/configuration.nix` (no lo importa): lo que no esté declarado en este repo desaparece al reconstruir. Lee los avisos de cada opción antes de empezar.

```
flake.nix                    entradas (nixpkgs fijado, home-manager, plasma-manager, fetch), usuario y hosts
modules/common.nix           paquetes, idioma, sonido, usuario, Nix, fuentes…
modules/niri.nix             sesión niri + Quickshell y los servicios que usa la barra
modules/boot-theme.nix       GRUB y SDDM con el tema Mono Nix (dotfiles/grub-theme, dotfiles/sddm-theme)
modules/gpu.nix              drivers de gráfica: AMD, Intel, NVIDIA o híbrida PRIME (mono.gpu.driver)
hosts/escritorio/            configuración del equipo + hardware-configuration.nix (marcador)
home/                        home-manager: shell, niri, KDE
dotfiles/                    Quickshell, tema, colores, fondos, Konsole, kitty, btop…
scripts/                     generadores del fondo y del tema
```

Requisitos: PC x86_64 con **UEFI**. Idioma, zona horaria y teclado vienen en español (`es_ES`, `Europe/Madrid`, teclado `es`): cámbialos en `modules/common.nix` si quieres otros.

## Antes de nada: elige tu usuario
En `flake.nix` cambia `user = "usuario";` por tu nombre de usuario (en minúsculas, sin espacios). Ese usuario se crea solo. En las opciones B y C tiene que ser **el mismo que ya usas**.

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
   nano flake.nix           # cambia user = "usuario";
   git add -A
   git -c user.name=local -c user.email=local@localhost commit -qm "Mi equipo"   # opcional: quita el aviso "Git tree is dirty"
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
6. Aparece GRUB con el tema y SDDM con la sesión **niri** (Plasma también en la lista).
7. **Copia el repo a tu carpeta** (abre una terminal con `Super+Enter`). `/etc/nixos` es de root, y sin este paso **Ajustes → Programas** (quitar programas) y **Actualizar el sistema** no pueden modificarlo:
   ```sh
   sudo cp -r /etc/nixos ~/mono-nix && sudo chown -R $USER: ~/mono-nix
   ```
   Desde aquí, reconstruye siempre desde `~/mono-nix`.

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
   git -c user.name=local -c user.email=local@localhost commit -qm "Mi equipo"   # opcional: quita el aviso "Git tree is dirty"
   ```
4. Primera reconstrucción, activando flakes solo para este comando (después ya quedan activados):
   ```sh
   sudo env NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --flake .#escritorio
   ```
5. `reboot` y entra desde SDDM.

### Antes de reconstruir (opciones B y C): revisa esto

Tu sistema ya tiene un `/etc/nixos/configuration.nix` que este flake va a sustituir. Comprueba lo siguiente para no perder nada importante:

- **Mismo usuario.** En `flake.nix`, `user` tiene que ser **exactamente** tu usuario actual. Si pones otro, NixOS borra el antiguo (estaba declarado en tu configuración) y crea uno nuevo sin contraseña; y el instalador gráfico no pone contraseña a root, así que te quedarías sin poder entrar. Con el mismo nombre conservas tu contraseña y tu carpeta personal.
- **`system.stateVersion`.** En `hosts/escritorio/configuration.nix` pon el mismo valor que tiene tu `/etc/nixos/configuration.nix` (la versión con la que instalaste), no el del repo.
- **Partición EFI.** Mira dónde está montada con `findmnt /boot /boot/efi`. El repo usa `/boot`; si la tuya está en `/boot/efi`, añade en `hosts/escritorio/configuration.nix`:
  ```nix
  boot.loader.efi.efiSysMountPoint = "/boot/efi";
  ```
- **Cifrado (LUKS).** Si cifraste el disco al instalar, copia a `hosts/escritorio/configuration.nix` las líneas `boot.initrd.luks…` (y las de `boot.initrd.secrets` / keyfile si las hay) de tu `/etc/nixos/configuration.nix`: algunas no están en el `hardware-configuration.nix` y sin ellas el sistema no arranca.
- **Hardware.** En vez de generarlo, también puedes copiar el que ya tienes: `cp /etc/nixos/hardware-configuration.nix hosts/escritorio/` (y `git add -A`).

Si cambias de cargador de arranque (el instalador suele poner systemd-boot y el repo usa GRUB), usa `nixos-rebuild boot` en vez de `switch` y reinicia. Si algo sale mal, en el menú de arranque elige la generación anterior: es tu sistema tal como estaba.

## Opción C — Sobre un NixOS ya instalado con entorno gráfico

Es igual que la opción B, pero desde la terminal de tu escritorio. Al reconstruir, **tu escritorio actual se sustituye por Mono Nix**: el gestor de inicio de sesión pasa a ser SDDM, con niri por defecto y Plasma 6 en la lista (también de respaldo).

1. Abre una terminal en tu escritorio. Las redes wifi que ya tengas guardadas se mantienen, porque NetworkManager sigue activo.
2. Descarga el repo:
   ```sh
   nix-shell -p git
   git clone https://github.com/dangarthor-sketch/mono-nix ~/mono-nix && cd ~/mono-nix
   ```
3. Pon tu usuario actual en `flake.nix` y prepara el hardware. Revisa la lista de [antes de reconstruir](#antes-de-reconstruir-opciones-b-y-c-revisa-esto):
   ```sh
   nano flake.nix           # user = "tu_usuario";
   cp /etc/nixos/hardware-configuration.nix hosts/escritorio/
   git add -A
   git -c user.name=local -c user.email=local@localhost commit -qm "Mi equipo"   # opcional: quita el aviso "Git tree is dirty"
   ```
4. Reconstruye con **`boot`**, no con `switch`. Con `switch` se cambiaría el gestor de inicio de sesión en caliente y te cerraría la sesión a mitad:
   ```sh
   sudo env NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild boot --flake .#escritorio
   reboot
   ```
5. Entra desde SDDM con la sesión **niri**.

Qué pasa con lo que ya tenías:
- **GNOME, Xfce u otro escritorio que no sea KDE:** desaparecen, igual que sus aplicaciones. Su configuración en `~/.config` se queda ahí y no molesta. Se puede mantener GNOME añadiéndolo al flake, pero junto con Plasma suele dar conflictos.
- **KDE Plasma:** se mantiene como sesión (y de respaldo), pero plasma-manager le aplica el tema Mono Nix y reescribe tu personalización.
- **Archivos de configuración que ya existían** (`~/.bashrc`, kitty…): home-manager los renombra a `*.hm-backup` en vez de fallar.
- **Espacio en disco:** la generación antigua, con tu escritorio de antes, se queda en el disco y te sirve para volver atrás. Cuando veas que todo funciona, libera el espacio con `sudo nix-collect-garbage -d`.

> El `hardware-configuration.nix` es específico de cada máquina (discos, módulos): genera siempre el tuyo. Mientras quede el marcador del repo, la configuración se construye (y `nix flake check` pasa), pero avisa y se niega a instalarse o aplicarse.
> Los flakes solo ven archivos añadidos a git: haz `git add` de lo nuevo antes de reconstruir.
> El aviso `warning: Git tree ... is dirty` solo significa que hay cambios sin commit (tu usuario y tu hardware): no impide nada. El commit del paso anterior lo quita. **No hagas `git push`** de ese commit: tu `hardware-configuration.nix` es solo de tu equipo.

## Programas incluidos

Todo se instala solo al reconstruir (está en `modules/common.nix`, `modules/niri.nix` y `home/`).

**Escritorio (sesión niri)**

| Programa | Para qué |
|----------|----------|
| niri | compositor Wayland de columnas desplazables (sesión por defecto en SDDM, pensada para portátil) |
| Quickshell | barra, dock, lanzador y panel rápido (wifi, bluetooth, volumen…) |
| Panel **Ajustes** (Quickshell) | dentro del lanzador y en el dock: wifi, bluetooth, sonido, pantalla (con **luz nocturna**), fondo, ventanas, ratón y teclado, **notificaciones** (no molestar), **barra y reloj**, energía, **programas** (tamaño de cada uno y quitarlos) y **almacenamiento** (qué ocupa cada carpeta, papelera, versiones antiguas de Nix); en Sistema, actualizar el sistema |
| Ajustes del sistema de KDE | ajustes avanzados (fuentes, impresoras…), desde el panel Ajustes |
| fuzzel | lanzador de apps alternativo |
| mako | notificaciones |
| swaybg · swayidle · swaylock | fondo de pantalla · salvapantallas a los 15 min (el logo de NixOS girando con `fetch`; también con un botón del lanzador o «Salvapantallas» en el menú), bloqueo 5 min después y pantalla apagada a los 10; también se bloquea al suspender o cerrar la tapa, con `Super+Alt+L` y con el botón «Bloquear»; en KDE el salvapantallas sale a los 5 min, antes del bloqueo |
| mono-potd | fondo «Imagen del día» de Firefox (Wikimedia): la baja al tener internet y mira cada hora si hay una nueva; en niri se elige en los fondos y en Plasma se pone sola hasta que eliges otro fondo en KDE |
| xwayland-satellite | apps X11 dentro de niri |
| pavucontrol · playerctl · brightnessctl | mezclador de audio · teclas multimedia · brillo |
| polkit-kde-agent | ventana de contraseña de administrador |
| KDE Plasma 6 | escritorio clásico pensado para PC y sesión de respaldo en SDDM si niri se rompe |

**Aplicaciones**

| Programa | Para qué |
|----------|----------|
| kitty | terminal (predeterminada) |
| Firefox | navegador |
| Dolphin · Ark · Filelight | archivos · comprimidos · ver qué ocupa espacio |
| VS Code · vim · neovim · Kate | editores (VS Code es el predeterminado; vim también está instalado, ver la [wiki](https://github.com/dangarthor-sketch/mono-nix/wiki/Primeros-pasos#editor-de-texto)) |
| Obsidian | notas |
| WordCraft · GridCraft · DeckCraft · PdfCraft · DesignCraft | ofimática [ArtCraft](https://github.com/storytold): textos, hojas de cálculo, presentaciones, PDF y maquetación (en alfa; `modules/artcraft.nix`) |
| VLC · mpv · Spotify | vídeo y música |
| Vesktop | Discord |
| KCalc · KDE Partition Manager | calculadora · particiones |
| KDE Connect | conectar el móvil |
| Flatpak | por si algo no está en nixpkgs |

**Terminal**

| Programa | Para qué |
|----------|----------|
| fetch · fastfetch | info del sistema (fetch sale al abrir la terminal) |
| btop · htop | monitor del sistema (btop con tema Mono Nix) |
| git · lazygit · gh | control de versiones · interfaz TUI · CLI de GitHub |
| ripgrep · fd · fzf | buscar texto · buscar archivos · buscador interactivo |
| bat · eza · tree | `cat` con colores · `ls` mejorado · árbol de carpetas |
| zoxide | `z carpeta` para saltar a directorios |
| tldr | ejemplos rápidos de comandos |
| ncdu | uso de disco |
| wget · curl | descargas |
| zip · unzip · p7zip | comprimir y descomprimir |
| wl-clipboard | `wl-copy` / `wl-paste` |
| cava · cmatrix · peaclock | visualizador de audio · efecto Matrix · reloj |

**Hardware y desarrollo**

| Programa | Para qué |
|----------|----------|
| alsa-utils · pciutils · usbutils · lshw | sonido · `lspci` · `lsusb` · inventario de hardware |
| powertop | consumo de energía |
| gcc · make | compilar C/C++ |
| Python 3 (numpy, matplotlib) | scripts y gráficas |
| Claude Code | asistente de programación en la terminal |

## Atajos principales (niri)
- `Super` (toque) / `Super+Espacio`: lanzador · `Super+Enter`: terminal (kitty) · `Super+E`: archivos · `Super+B`: navegador · `Super+Q`: cerrar ventana
- `Super+Alt+L`: bloquear la pantalla · `Super+K`: ver todos los atajos · `Super+Shift+E`: cerrar sesión

## Mantenimiento
- **Sin comandos**: abre «Configuración de NixOS» en el lanzador (VS Code) y pulsa **Ctrl+Shift+B** para aplicar cambios, o **Ctrl+Shift+P → «Tasks: Run Task»** para actualizar, liberar espacio o subir a git. Chuleta: [COMANDOS.md](COMANDOS.md).
- Actualizar todo: `nix flake update && sudo nixos-rebuild switch --flake .#escritorio`
- Probar sin activar: `nixos-rebuild build --flake .#escritorio`
- Volver a la generación anterior: `sudo nixos-rebuild switch --rollback`
- Los flakes solo ven archivos añadidos a git: haz `git add` de lo nuevo antes de reconstruir.

## Regenerar el tema
```sh
python3 scripts/gen_wave.py            # fondo  → copiar a dotfiles/wallpapers/
python3 scripts/gen_contours.py        # fondo de curvas de nivel (escribe en dotfiles/wallpapers/)
python3 scripts/gen_lock.py            # fondo de la pantalla de bloqueo (escribe en dotfiles/)
python3 scripts/gen_boot.py            # arte de GRUB y SDDM: fondo con el copo de NixOS, piezas e iconos
python3 scripts/gen_panel_theme.py 14  # radio de los paneles de Plasma (escribe en dotfiles/plasma-theme/)
```
