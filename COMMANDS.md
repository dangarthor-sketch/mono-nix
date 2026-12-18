# Command cheat sheet

Open this folder in VS Code (launcher → **Configuración de NixOS**) and use the tasks:
**Ctrl+Shift+B** = *Apply changes* · **Ctrl+Shift+P → "Tasks: Run Task"** = all of them.

| I want to… | VS Code task | Equivalent command |
|---|---|---|
| Apply what I changed | Apply changes | `sudo nixos-rebuild switch --flake .#$(hostname)` |
| Test without applying | Check it builds | `nix build --no-link .#nixosConfigurations.$(hostname).config.system.build.toplevel` |
| Save to GitHub | Commit and push | `git add -A && git commit -m "message" && git push` |
| Update programs | Update the system | `nix flake update && sudo nixos-rebuild switch --flake .#$(hostname)` |
| Free up space | Free up space | `sudo nix-collect-garbage --delete-older-than 7d` |
| See what I touched | Show uncommitted changes | `git status` |

## Where things are

| File | What it holds |
|---|---|
| `modules/common.nix` | system-wide installed programs |
| `home/shell.nix` | editor, terminal, file associations |
| `home/niri.nix` | niri shortcuts and behaviour |
| `home/kde.nix` | KDE Plasma settings |
| `hosts/escritorio/` | this machine's specifics (user, language, disks) |
| `dotfiles/` | config files copied as-is |

## If something goes wrong

- The system doesn't boot properly → pick an older generation in the GRUB menu.
- Undo the last applied change: `sudo nixos-rebuild switch --rollback`
- Stuck in vim: `Esc`, then `:q!` and Enter.
