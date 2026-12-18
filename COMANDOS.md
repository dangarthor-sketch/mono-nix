# Chuleta de comandos

Abre esta carpeta en VS Code (lanzador → **Configuración de NixOS**) y usa las tareas:
**Ctrl+Shift+B** = *Aplicar cambios / Apply changes* · **Ctrl+Shift+P → «Tasks: Run Task»** = todas.

| Qué quiero hacer | Tarea de VS Code | Comando equivalente |
|---|---|---|
| Aplicar lo que he cambiado | Aplicar cambios / Apply changes | `sudo nixos-rebuild switch --flake .#$(hostname)` |
| Probar sin aplicar | Comprobar que compila / Check it builds | `nix build --no-link .#nixosConfigurations.$(hostname).config.system.build.toplevel` |
| Guardar en GitHub | Guardar en git y subir / Commit and push | `git add -A && git commit -m "mensaje" && git push` |
| Actualizar programas | Actualizar el sistema / Update the system | `nix flake update && sudo nixos-rebuild switch --flake .#$(hostname)` |
| Liberar espacio | Liberar espacio / Free up space | `sudo nix-collect-garbage --delete-older-than 7d` |
| Ver qué he tocado | Ver cambios sin guardar / Show uncommitted changes | `git status` |

## Dónde está cada cosa

| Archivo | Qué contiene |
|---|---|
| `modules/common.nix` | programas instalados para todo el sistema |
| `home/shell.nix` | editor, terminal, asociaciones de archivos |
| `home/niri.nix` | atajos y comportamiento de niri |
| `home/kde.nix` | configuración de KDE Plasma |
| `hosts/escritorio/` | lo específico de este ordenador (usuario, idioma, discos) |
| `dotfiles/` | archivos de configuración que se copian tal cual |

## Si algo sale mal

- El sistema no arranca bien → en el menú de GRUB elige una generación anterior.
- Deshacer el último cambio aplicado: `sudo nixos-rebuild switch --rollback`
- Atrapado en vim: `Esc`, luego `:q!` y Enter.
