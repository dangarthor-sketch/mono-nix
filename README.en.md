# Mono Nix 🖤 — A minimalist black-and-white NixOS desktop

[Español](README.md) · **English**

![Mono Nix desktop](screenshots/en/desktop.png)

<table>
<tr>
<td><img src="screenshots/en/launcher.png" alt="App launcher"><br><sub>Launcher: greeting, favorites, recent apps and a calculator in the search box</sub></td>
<td><img src="screenshots/en/settings.png" alt="Settings: Programs"><br><sub>Settings → Programs: how much each one takes, and remove it</sub></td>
</tr>
<tr>
<td><img src="screenshots/en/storage.png" alt="Settings: Storage"><br><sub>Settings → Storage: what each folder takes</sub></td>
<td><img src="screenshots/en/wallpapers.png" alt="Wallpapers"><br><sub>Button next to the clock: wallpapers, animated ones too (video/GIF)</sub></td>
</tr>
<tr>
<td><img src="screenshots/en/cpu.png" alt="CPU menu"><br><sub>CPU, RAM and disk in the bar: each one opens a menu with a graph and processes</sub></td>
<td><img src="screenshots/en/panel.png" alt="Bar sound menu"><br><sub>Sound, Wi-Fi and Bluetooth menus</sub></td>
</tr>
<tr>
<td><img src="screenshots/en/windows.png" alt="Tiled windows with niri"><br><sub>Windows in columns with niri</sub></td>
<td><img src="screenshots/en/kde.png" alt="KDE Plasma desktop"><br><sub>KDE Plasma 6 session with the Mono Nix theme: floating taskbar at the bottom</sub></td>
</tr>
<tr>
<td><img src="screenshots/en/tools.png" alt="Bar tools"><br><sub>Tools: screenshots, screen recording, color picker and clipboard history</sub></td>
<td><img src="screenshots/en/dock-menu.png" alt="Dock right-click menu"><br><sub>Right-click on the dock: pin, reorder, open at login, move to another workspace, close</sub></td>
</tr>
<tr>
<td><img src="screenshots/en/appearance.png" alt="Settings: Appearance"><br><sub>Settings → Appearance: wallpaper, accent color and sizes</sub></td>
<td><img src="screenshots/en/dock-settings.png" alt="Settings: Dock & startup"><br><sub>Settings → Dock & startup: pinned apps and login apps</sub></td>
</tr>
<tr>
<td colspan="2"><img src="screenshots/screensaver.gif" alt="Screensaver: NixOS logo spinning in 3D"><br><sub>Screensaver: the NixOS logo spinning in 3D with <code>fetch</code> (<code>mono-screensaver</code>)</sub></td>
</tr>
</table>

A NixOS 26.11 configuration declared entirely in one flake: a **niri + Quickshell** session (bar, dock, launcher, Wi-Fi/Bluetooth/volume panel) with the **Mono Nix** theme (black/white + Nix blue), plus **KDE Plasma 6** as a second and fallback session in SDDM.

**niri or KDE?** Both sessions are installed and you pick one in SDDM. **KDE Plasma** is meant for the **desktop PC** (big screen, mouse, classic desktop) and **niri** for the **laptop** (column tiling, keyboard-driven, lighter). It's just a suggestion: use whichever you like, on whatever machine you want. Plasma also works as a **fallback session**: if tweaking the niri or Quickshell config breaks something (it happens a lot when copying dotfiles), log into Plasma from SDDM and fix it from there.

Made for **regular keyboards** (desktop PC or laptop): F1–F12 work as usual and a short tap of Super opens the start menu.

The flake declares everything (themed GRUB, SDDM, niri, Quickshell, Plasma, PipeWire audio, NetworkManager, Bluetooth, fonts, applications), so **it installs from scratch without any desktop or window manager**: all you need is a console.

> **Language:** the interface (bar, dock, launcher, Settings panel) follows the system language: Spanish if it's Spanish, English otherwise. You can also pick it in **Settings → System → Interface language**. The system defaults (locale, time zone, keyboard) are Spanish: see [Language, time zone and keyboard](#language-time-zone-and-keyboard).

📖 **Full documentation in the [wiki](https://github.com/dangarthor-sketch/mono-nix/wiki/Home-(English)).**

## Which option is mine?

| Your situation | Follow |
|---|---|
| Empty machine (or you'll wipe the disk) booting the **minimal NixOS ISO** | [Option A](#option-a--fresh-install-from-the-minimal-iso-no-desktop) |
| You already have **NixOS without a desktop**: installed from the minimal ISO, or with the graphical installer choosing *No desktop* | [Option B](#option-b--on-top-of-an-existing-nixos-without-a-desktop) |
| You already have **NixOS with a desktop** (GNOME, KDE, Xfce…), e.g. from the graphical installer | [Option C](#option-c--on-top-of-an-existing-nixos-with-a-desktop) |
| You already run Mono Nix and want to update or undo a change | [Maintenance](#maintenance) |

In B and C the flake **fully replaces** your `/etc/nixos/configuration.nix` (it does not import it): anything not declared in this repo goes away on rebuild. Read the warnings of each option before you start.

```
flake.nix                    inputs (pinned nixpkgs, home-manager, plasma-manager, fetch), user and hosts
modules/common.nix           packages, locale, audio, user, Nix, fonts…
modules/niri.nix             niri + Quickshell session and the services the bar uses
modules/boot-theme.nix       GRUB and SDDM with the Mono Nix theme (dotfiles/grub-theme, dotfiles/sddm-theme)
modules/gpu.nix              GPU drivers: AMD, Intel, NVIDIA or hybrid PRIME (mono.gpu.driver)
hosts/escritorio/            machine configuration + hardware-configuration.nix (placeholder)
home/                        home-manager: shell, niri, KDE
dotfiles/                    Quickshell, theme, colors, wallpapers, Konsole, kitty, btop…
scripts/                     wallpaper and theme generators
```

Requirements: an x86_64 PC with **UEFI**.

## First of all: choose your user
In `flake.nix` change `user = "usuario";` to your username (lowercase, no spaces). That user is created automatically. In options B and C it must be **the same one you already use**.

## Language, time zone and keyboard
They default to Spanish (`es_ES`, `Europe/Madrid`, keyboard `es`). To change them:

- **Locale and time zone:** in `modules/common.nix`, edit `i18n.defaultLocale`, `i18n.extraLocaleSettings` and `time.timeZone` (e.g. `en_US.UTF-8`, `Europe/London`).
- **Console and X11 keyboard:** in `modules/common.nix`, edit `console.keyMap` and `services.xserver.xkb` (e.g. `us`).
- **niri keyboard:** in `home/niri.nix`, edit the `xkb` layout inside `input { keyboard { … } }`. You can also change it later from **Settings → Mouse & keyboard** (*Ratón y teclado*).

The Quickshell interface switches to English by itself when the system locale isn't Spanish. Translations live in `dotfiles/quickshell/Tr.qml`.

---

## Option A — Fresh install from the minimal ISO (no desktop)

1. Boot the **minimal NixOS ISO** in UEFI mode. Get online: Ethernet just works; for Wi-Fi use `sudo systemctl start wpa_supplicant` + `wpa_cli` (or `nmtui` if your ISO has it).
2. Partition and mount on `/mnt` (example for a whole `/dev/sda` disk; **this wipes the disk**, check the name with `lsblk`):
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
3. Download the repo and generate your machine's hardware config:
   ```sh
   nix-shell -p git
   git clone https://github.com/dangarthor-sketch/mono-nix /mnt/etc/nixos
   cd /mnt/etc/nixos
   nixos-generate-config --root /mnt --show-hardware-config > hosts/escritorio/hardware-configuration.nix
   nano flake.nix           # change user = "usuario";
   git add -A
   git -c user.name=local -c user.email=local@localhost commit -qm "My machine"   # optional: silences the "Git tree is dirty" warning
   ```
4. Install (it asks for the root password at the end):
   ```sh
   NIX_CONFIG="experimental-features = nix-command flakes" nixos-install --flake /mnt/etc/nixos#escritorio
   ```
5. Set your user's password and reboot:
   ```sh
   nixos-enter --root /mnt -c 'passwd YOUR_USER'
   reboot
   ```
6. You'll see the themed GRUB and SDDM with the **niri** session (Plasma is in the list too).
7. **Copy the repo to your home folder** (open a terminal with `Super+Enter`). `/etc/nixos` belongs to root, and without this step **Settings → Programs** (removing programs) and **Update the system** can't modify it:
   ```sh
   sudo cp -r /etc/nixos ~/mono-nix && sudo chown -R $USER: ~/mono-nix
   ```
   From now on, always rebuild from `~/mono-nix`.

## Option B — On top of an existing NixOS without a desktop

1. Log in on the console with your user (it needs `sudo`). Get online (`nmtui` if you have NetworkManager, or Ethernet).
2. Download the repo (a minimal NixOS has neither git nor flakes yet):
   ```sh
   nix-shell -p git
   git clone https://github.com/dangarthor-sketch/mono-nix ~/mono-nix && cd ~/mono-nix
   ```
3. Put your user in `flake.nix` (**the same one you already use**, so you don't lose your account) and generate the hardware config:
   ```sh
   nano flake.nix           # user = "your_user";
   nixos-generate-config --show-hardware-config > hosts/escritorio/hardware-configuration.nix
   git add -A
   git -c user.name=local -c user.email=local@localhost commit -qm "My machine"   # optional: silences the "Git tree is dirty" warning
   ```
4. First rebuild, enabling flakes just for this command (they stay enabled afterwards):
   ```sh
   sudo env NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --flake .#escritorio
   ```
5. `reboot` and log in from SDDM.

### Before rebuilding (options B and C): check this

Your system already has an `/etc/nixos/configuration.nix` that this flake will replace. Check the following so you don't lose anything important:

- **Same user.** In `flake.nix`, `user` must be **exactly** your current username. If you pick another, NixOS deletes the old one (it was declared in your configuration) and creates a new one without a password; and the graphical installer doesn't set a root password, so you'd be locked out. With the same name you keep your password and your home folder.
- **`system.stateVersion`.** In `hosts/escritorio/configuration.nix` use the same value as in your `/etc/nixos/configuration.nix` (the version you installed with), not the repo's.
- **EFI partition.** Check where it's mounted with `findmnt /boot /boot/efi`. The repo uses `/boot`; if yours is at `/boot/efi`, add to `hosts/escritorio/configuration.nix`:
  ```nix
  boot.loader.efi.efiSysMountPoint = "/boot/efi";
  ```
- **Encryption (LUKS).** If you encrypted the disk during install, copy the `boot.initrd.luks…` lines (and `boot.initrd.secrets` / keyfile ones, if any) from your `/etc/nixos/configuration.nix` into `hosts/escritorio/configuration.nix`: some of them aren't in `hardware-configuration.nix` and without them the system won't boot.
- **Hardware.** Instead of generating it, you can also copy the one you have: `cp /etc/nixos/hardware-configuration.nix hosts/escritorio/` (and `git add -A`).

If you're switching bootloaders (the installer usually sets up systemd-boot and the repo uses GRUB), use `nixos-rebuild boot` instead of `switch` and reboot. If something goes wrong, pick the previous generation in the boot menu: it's your system exactly as it was.

## Option C — On top of an existing NixOS with a desktop

Same as option B, but from your desktop's terminal. When you rebuild, **your current desktop is replaced by Mono Nix**: the login manager becomes SDDM, with niri by default and Plasma 6 in the list (also as a fallback).

1. Open a terminal on your desktop. Your saved Wi-Fi networks are kept, since NetworkManager stays enabled.
2. Download the repo:
   ```sh
   nix-shell -p git
   git clone https://github.com/dangarthor-sketch/mono-nix ~/mono-nix && cd ~/mono-nix
   ```
3. Put your current user in `flake.nix` and prepare the hardware config. Go through the [before rebuilding](#before-rebuilding-options-b-and-c-check-this) list:
   ```sh
   nano flake.nix           # user = "your_user";
   cp /etc/nixos/hardware-configuration.nix hosts/escritorio/
   git add -A
   git -c user.name=local -c user.email=local@localhost commit -qm "My machine"   # optional: silences the "Git tree is dirty" warning
   ```
4. Rebuild with **`boot`**, not `switch`. With `switch` the login manager would be swapped live and log you out halfway:
   ```sh
   sudo env NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild boot --flake .#escritorio
   reboot
   ```
5. Log in from SDDM with the **niri** session.

What happens to what you already had:
- **GNOME, Xfce or any desktop other than KDE:** they go away, along with their apps. Their settings in `~/.config` stay there and don't get in the way. You could keep GNOME by adding it to the flake, but alongside Plasma it tends to conflict.
- **KDE Plasma:** kept as a session (and fallback), but plasma-manager applies the Mono Nix theme and overwrites your customization.
- **Existing config files** (`~/.bashrc`, kitty…): home-manager renames them to `*.hm-backup` instead of failing.
- **Disk space:** the old generation, with your previous desktop, stays on disk so you can roll back. Once everything works, free the space with `sudo nix-collect-garbage -d`.

> `hardware-configuration.nix` is specific to each machine (disks, modules): always generate your own. While the repo's placeholder is still there, the configuration builds (and `nix flake check` passes), but it warns and refuses to be installed or applied.
> Flakes only see files added to git: `git add` anything new before rebuilding.
> The `warning: Git tree ... is dirty` message only means there are uncommitted changes (your user and your hardware): it doesn't block anything. The commit in the previous step silences it. **Don't `git push`** that commit: your `hardware-configuration.nix` belongs to your machine only.

## Included software

Everything is installed on rebuild (see `modules/common.nix`, `modules/niri.nix` and `home/`).

**Desktop (niri session)**

| Program | Purpose |
|----------|----------|
| niri | scrollable-tiling Wayland compositor (default session in SDDM, meant for laptops) |
| Quickshell | bar, dock, launcher and quick panel (Wi-Fi, Bluetooth, volume…) |
| **Settings** panel (Quickshell) | in the launcher and the dock: Wi-Fi, Bluetooth, sound, display (with **night light**), wallpaper, windows, mouse & keyboard, **notifications** (do not disturb), **bar & clock**, power, **programs** (size of each one, remove them) and **storage** (what each folder takes, trash, old Nix versions); in System, update the system |
| KDE System Settings | advanced settings (fonts, printers…), from the Settings panel |
| fuzzel | alternative app launcher |
| mako | notifications |
| swaybg · swayidle · swaylock | wallpaper · screensaver after 15 min (the NixOS logo spinning with `fetch`; also from a launcher button or “Salvapantallas” in the app menu), lock 5 min later and screen off at 10; it also locks on suspend or lid close, with `Super+Alt+L` and with the “Lock” button; on KDE the screensaver starts after 5 min, before the lock screen |
| mono-potd | Firefox's “Picture of the day” wallpaper (Wikimedia): downloaded once online and checked hourly for a new one; in niri pick it in the wallpaper list, in Plasma it is set automatically until you choose another wallpaper in KDE |
| xwayland-satellite | X11 apps inside niri |
| pavucontrol · playerctl · brightnessctl | audio mixer · media keys · brightness |
| polkit-kde-agent | admin password prompt |
| KDE Plasma 6 | classic desktop meant for PC, and fallback session in SDDM if niri breaks |

**Applications**

| Program | Purpose |
|----------|----------|
| kitty | terminal (default) |
| Firefox | web browser |
| Dolphin · Ark · Filelight | files · archives · disk usage |
| VS Code · vim · neovim · Kate | editors (VS Code is the default; vim is installed too, see the [wiki](https://github.com/dangarthor-sketch/mono-nix/wiki/Getting-started#text-editor)) |
| Obsidian | notes |
| WordCraft · GridCraft · DeckCraft · PdfCraft · DesignCraft | [ArtCraft](https://github.com/storytold) office apps: documents, spreadsheets, slides, PDF and page layout (alpha; `modules/artcraft.nix`) |
| VLC · mpv · Spotify | video and music |
| Vesktop | Discord |
| KCalc · KDE Partition Manager | calculator · partitions |
| KDE Connect | connect your phone |
| Flatpak | for anything not in nixpkgs |

**Terminal**

| Program | Purpose |
|----------|----------|
| fetch · fastfetch | system info (fetch runs when a terminal opens) |
| btop · htop | system monitor (btop with the Mono Nix theme) |
| git · lazygit · gh | version control · TUI · GitHub CLI |
| ripgrep · fd · fzf | search text · find files · fuzzy finder |
| bat · eza · tree | colorful `cat` · better `ls` · directory tree |
| zoxide | `z folder` to jump to directories |
| tldr | quick command examples |
| ncdu | disk usage |
| wget · curl | downloads |
| zip · unzip · p7zip | compress and extract |
| wl-clipboard | `wl-copy` / `wl-paste` |
| cava · cmatrix · peaclock | audio visualizer · Matrix effect · clock |

**Hardware and development**

| Program | Purpose |
|----------|----------|
| alsa-utils · pciutils · usbutils · lshw | sound · `lspci` · `lsusb` · hardware inventory |
| powertop | power usage |
| gcc · make | build C/C++ |
| Python 3 (numpy, matplotlib) | scripts and plots |
| Claude Code | coding assistant in the terminal |

## Main shortcuts (niri)
- `Super` (tap) / `Super+Space`: launcher · `Super+Enter`: terminal (kitty) · `Super+E`: files · `Super+B`: browser · `Super+Q`: close window
- `Super+Alt+L`: lock the screen · `Super+K`: show all shortcuts · `Super+Shift+E`: log out

## Maintenance
- **No commands needed**: open "Configuración de NixOS" from the launcher (VS Code) and press **Ctrl+Shift+B** to apply changes, or **Ctrl+Shift+P → "Tasks: Run Task"** to update, free up space or push to git. Cheat sheet: [COMMANDS.md](COMMANDS.md).
- Update everything: `nix flake update && sudo nixos-rebuild switch --flake .#escritorio`
- Build without activating: `nixos-rebuild build --flake .#escritorio`
- Go back to the previous generation: `sudo nixos-rebuild switch --rollback`
- Flakes only see files added to git: `git add` anything new before rebuilding.

## Regenerating the theme
```sh
python3 scripts/gen_wave.py            # wallpaper → copy to dotfiles/wallpapers/
python3 scripts/gen_contours.py        # contour-lines wallpaper (writes to dotfiles/wallpapers/)
python3 scripts/gen_lock.py            # lock screen background (writes to dotfiles/)
python3 scripts/gen_boot.py            # GRUB and SDDM art: NixOS snowflake background, pieces and icons
python3 scripts/gen_panel_theme.py 14  # Plasma panel radius (writes to dotfiles/plasma-theme/)
```
