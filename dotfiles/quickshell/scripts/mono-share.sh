#!/bin/sh
# Programas compartidos entre usuarios (lo usa Shared.qml).
#
#   mono-share.sh publish on|off   publica (u oculta) la lista de programas que este
#                                  usuario ha instalado solo para él
#   mono-share.sh list             programas que comparten los demás (TSV, ver abajo)
#   mono-share.sh run DUEÑO ID     abre ese programa con la cuenta del dueño; su
#                                  contraseña llega por stdin (mono-runas.py)
#
# Cada usuario escribe /var/lib/mono-nix/shared/<usuario>/apps.tsv (modules/users.nix):
#   id  nombre  icono  orden
# Los iconos que viven en su carpeta personal (que los demás no pueden leer) se
# copian al lado. Solo se publica lo que no está ya para todos (sistema o
# Flatpak del sistema): Flatpak --user, nix profile, paquetes de home-manager,
# AppImages con su .desktop en ~/.local/share/applications…
#
# Salida de `list`: dueño  nombre-del-dueño  id  nombre  icono

set -u
base=/var/lib/mono-nix/shared
me=$(id -un)
dir="$base/$me"

user_dirs() {
    printf '%s\n' "$HOME/.local/share/flatpak/exports/share" "$HOME/.local/share" \
        "$HOME/.nix-profile/share" "$HOME/.local/state/nix/profile/share" "/etc/profiles/per-user/$me/share"
}

# Icono por nombre → archivo (o el nombre tal cual si es del tema)
find_icon() {
    i=$1
    case "$i" in /*) [ -r "$i" ] && { echo "$i"; return; }; echo ""; return ;; esac
    for b in $(user_dirs); do
        for p in icons/hicolor/scalable/apps/$i.svg icons/hicolor/256x256/apps/$i.png icons/hicolor/512x512/apps/$i.png \
                 icons/hicolor/128x128/apps/$i.png icons/hicolor/64x64/apps/$i.png icons/hicolor/48x48/apps/$i.png \
                 pixmaps/$i.png pixmaps/$i.svg; do
            [ -r "$b/$p" ] && { echo "$b/$p"; return; }
        done
    done
    echo "$i"
}

publish() {
    [ -d "$base" ] || exit 0
    if [ "${1:-on}" = off ]; then rm -rf "$dir"; exit 0; fi
    # Una carpeta con nuestro nombre que no es nuestra: no tocarla (y list la ignora)
    if [ -e "$dir" ] && [ "$(stat -c %U "$dir")" != "$me" ]; then echo "ERROR $dir no es tuya"; exit 1; fi
    mkdir -p "$dir/icons" && chmod 755 "$dir" "$dir/icons"
    tmp="$dir/apps.tsv.tmp"; : > "$tmp"; chmod 644 "$tmp"
    sys=$(ls /run/current-system/sw/share/applications /var/lib/flatpak/exports/share/applications 2>/dev/null | grep '\.desktop$')
    seen=""
    for b in $(user_dirs); do
        for f in "$b"/applications/*.desktop; do
            [ -r "$f" ] || continue
            id=$(basename "$f" .desktop)
            case " $seen " in *" $id "*) continue ;; esac
            case "$id" in mono-*) continue ;; esac   # ayudantes del escritorio: todos los tienen
            printf '%s\n' "$sys" | grep -qx "$id.desktop" && continue
            seen="$seen $id"
            line=$(awk -F= '
                /^\[/ { main = ($0 == "[Desktop Entry]"); next }
                !main { next }
                $1 == "Type" && $2 != "Application" { bad = 1 }
                $1 == "Name" && name == "" { name = substr($0, 6) }
                $1 == "Icon" && icon == "" { icon = substr($0, 6) }
                $1 == "Exec" && exec == "" { exec = substr($0, 6) }
                ($1 == "NoDisplay" || $1 == "Hidden") && $2 == "true" { bad = 1 }
                END { if (!bad && name != "" && exec != "") { gsub(/\t/, " ", name); print name "\t" icon } }' "$f")
            [ -n "$line" ] || continue
            name=${line%%	*}; icon=${line#*	}
            ic=$(find_icon "$icon")
            case "$ic" in
                /*) real=$(readlink -f "$ic")
                    case "$real" in
                        /nix/store/*) ic=$real ;;   # el store lo puede leer cualquiera
                        *) ext=${real##*.}; cp -f "$real" "$dir/icons/$id.$ext" 2>/dev/null \
                               && chmod 644 "$dir/icons/$id.$ext" && ic="$dir/icons/$id.$ext" || ic="" ;;
                    esac ;;
            esac
            printf '%s\t%s\t%s\n' "$id" "$name" "$ic" >> "$tmp"
            # El .desktop también (el lanzador lo lee al abrirlo; Exec se ejecuta como el dueño)
            cp -f "$f" "$dir/$id.desktop" 2>/dev/null && chmod 644 "$dir/$id.desktop"
        done
    done
    # Quitar los .desktop e iconos de programas que ya no están
    for f in "$dir"/*.desktop "$dir"/icons/*; do
        [ -e "$f" ] || continue
        i=$(basename "$f"); i=${i%.*}
        case " $seen " in *" $i "*) ;; *) rm -f "$f" ;; esac
    done
    mv "$tmp" "$dir/apps.tsv"
}

list() {
    for d in "$base"/*/; do
        [ -d "$d" ] || continue
        o=$(basename "$d")
        [ "$o" = "$me" ] && continue
        # Solo carpetas creadas por su dueño (nadie puede publicar en nombre de otro)
        [ "$(stat -c %U "$d")" = "$o" ] && [ "$(stat -c %U "$d/apps.tsv" 2>/dev/null)" = "$o" ] || continue
        full=$(getent passwd "$o" | cut -d: -f5 | cut -d, -f1)
        [ -n "$(getent passwd "$o")" ] || continue
        awk -F'\t' -v O="$o" -v N="${full:-$o}" 'NF >= 2 { print O "\t" N "\t" $1 "\t" $2 "\t" $3 }' "$d/apps.tsv"
    done
}

run() {
    o=$1; id=$2
    d="$base/$o"
    f="$d/$id.desktop"
    [ "$(stat -c %U "$d" 2>/dev/null)" = "$o" ] && [ "$(stat -c %U "$f" 2>/dev/null)" = "$o" ] || { echo "ERROR ese programa ya no está"; exit 1; }
    # Exec sin los códigos %f/%U… ni los @@ de Flatpak
    cmd=$(awk -F= '/^\[/ { main = ($0 == "[Desktop Entry]"); next }
                   main && $1 == "Exec" { print substr($0, 6); exit }' "$f" \
          | sed 's/ *@@[uf]\? *%[fFuU]* *@@/ /g; s/ *@@[uf]\?//g; s/%[fFuUdDnNvmk]//g; s/%i//g; s/%c//g; s/%%/%/g')
    [ -n "$cmd" ] || { echo "ERROR no se pudo leer cómo se abre"; exit 1; }
    exec python3 -I "$(dirname "$0")/mono-runas.py" "$o" "$cmd"
}

case "${1:-}" in
    publish) publish "${2:-on}" ;;
    list) list ;;
    run) run "$2" "$3" ;;
    *) sed -n '2,17p' "$0"; exit 1 ;;
esac
