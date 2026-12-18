#!/bin/sh
# Ayudante de Ajustes → Programas (lo llama SettingsPage.qml).
#
#   mono-apps.sh list            programas instalados, uno por línea (TSV, ver abajo)
#   mono-apps.sh remove ARCHIVO LÍNEA PALABRA
#                                quita PALABRA de la lista de paquetes en ARCHIVO:LÍNEA
#   mono-apps.sh undo            deshace lo último que se quitó de la configuración
#   mono-apps.sh pending         qué se ha quitado y falta aplicar (una línea por programa)
#   mono-apps.sh apply           aplica los cambios (nixos-rebuild, pide la contraseña)
#   mono-apps.sh update          actualiza el flake (flake.lock) y aplica (pide contraseña)
#   mono-apps.sh gc              borra versiones del sistema de hace más de 7 días (pide contraseña)
#   mono-apps.sh store           tamaño de Nix: "total  sistema-actual  nº-de-versiones" (bytes)
#   mono-apps.sh flatpak-remove ID user|system
#   mono-apps.sh profile-remove NOMBRE
#
# Con MONO_GUI=1 (lo pone Quickshell, Jobs.qml) apply/update/gc no esperan a
# Intro y piden la contraseña con la ventana de polkit (run0) en vez de sudo.
#
# Salida de `list` (separada por tabuladores):
#   tipo  ruta/id  paquete  nombre  icono  tamaño-propio  tamaño-que-liberaría  quitable  escritorio
# tipo: nix (configuración), profile (nix profile) o flatpak.
# quitable: "ARCHIVO:LÍNEA:PALABRA" si está en una lista de paquetes de la configuración,
#   "system" si es parte del escritorio (niri.nix…), "multi" si sale en varias listas.
# Los tamaños de Nix se guardan en caché hasta que cambia el sistema.

set -u
gui=${MONO_GUI:-}
pause() { [ -n "$gui" ] || { printf '\nIntro para cerrar…'; read -r _; }; }
# Ejecutar como root: ventana de contraseña (polkit) desde la interfaz, sudo en la terminal.
# run0 (systemd) pide la contraseña con polkit sin necesitar setuid; en NixOS
# pkexec no es setuid y falla ("pkexec must be setuid root").
asroot() {
    if [ -z "$gui" ]; then sudo "$@"
    elif command -v run0 >/dev/null; then run0 "$(command -v env)" PATH="$PATH" HOME=/root "$@" </dev/null
    else pkexec "$(command -v env)" PATH="$PATH" HOME=/root "$@"; fi
}
cache="${XDG_CACHE_HOME:-$HOME/.cache}/mono-nix"
mkdir -p "$cache"
host=$(hostname)

# Carpeta del flake: la que define este equipo (mkHost "<hostname>")
repo() {
    for d in "${MONO_NIX_REPO:-}" "$HOME/nixos-config" "$HOME/mono-nix" /etc/nixos; do
        [ -n "$d" ] && [ -f "$d/flake.nix" ] && grep -q "mkHost \"$host\"" "$d/flake.nix" && { echo "$d"; return; }
    done
}

# "longitud  ruta" de los paquetes que están en listas de la configuración:
# environment.systemPackages / home.packages / users.users.*.packages
config_tokens() {
    r=$(repo); [ -n "$r" ] || return 0
    # Lo de niri.nix, boot-theme.nix y gpu.nix es el propio escritorio: se marca
    # como protegido (columna 4) y no se ofrece para quitar.
    find "$r" -name '*.nix' -not -path '*/.git/*' | while read -r f; do
        case "${f##*/}" in niri.nix|boot-theme.nix|gpu.nix) prot=1 ;; *) prot=0 ;; esac
        awk -v F="$f" -v P="$prot" '
            !inb && /(systemPackages|home\.packages|[^A-Za-z]packages)[ \t]*=/ && /\[/ { inb = 1; depth = 0 }
            inb {
                code = $0; sub(/#.*/, "", code)
                if (depth == 0) { code = substr(code, index(code, "[") + 1); depth = 1 }
                o = gsub(/\[/, "[", code); c = gsub(/\]/, "]", code)
                # solo elementos sueltos de la lista (no listas anidadas como python3.withPackages)
                if (o == 0 && depth == 1) {
                    n = split(code, w, /[ \t]+/)
                    for (i = 1; i <= n; i++)
                        if (w[i] ~ /^[A-Za-z_][A-Za-z0-9_.-]*$/) {
                            last = w[i]; sub(/.*\./, "", last)
                            print last "\t" w[i] "\t" F ":" NR "\t" P
                        }
                }
                depth += o - c
                if (depth <= 0) inb = 0
            }' "$f"
    done
}

list() {
    sw=$(readlink -f /run/current-system/sw)
    usr=$(readlink -f "/etc/profiles/per-user/$USER" 2>/dev/null)
    prof=$(readlink -f "$HOME/.nix-profile" 2>/dev/null)
    key="$sw $usr $prof"

    # Paquetes: lo que enlazan los perfiles del sistema, del usuario y nix profile
    if [ ! -f "$cache/apps.key" ] || [ "$(cat "$cache/apps.key")" != "$key" ]; then
        {
            nix-store -q --references "$sw" | sed 's/^/nix\t/'
            [ -n "$usr" ] && nix-store -q --references "$usr" | sed 's/^/nix\t/'
            [ -n "$prof" ] && [ -d "$prof" ] && nix-store -q --references "$prof" 2>/dev/null \
                | grep -v -- '-user-environment$' | sed 's/^/profile\t/'
        } | grep -v -- '-man$\|-doc$\|-info$\|-devdoc$' | sort -u -k2,2 > "$cache/apps.roots"

        # Dependencias de cada paquete y tamaño de cada ruta
        # (cada tarea escribe en su archivo: en paralelo las salidas se mezclarían)
        rm -rf "$cache/apps.tmp"; mkdir -p "$cache/apps.tmp"
        cut -f2 "$cache/apps.roots" | xargs -P4 -I{} sh -c \
            'nix-store -q --requisites "$1" | sed "s|^|$1\t|" > "$2/${1##*/}"' sh {} "$cache/apps.tmp"
        cat "$cache/apps.tmp"/* > "$cache/apps.reqs"; rm -rf "$cache/apps.tmp"
        cut -f2 "$cache/apps.reqs" | sort -u | xargs nix path-info -s 2>/dev/null \
            | awk '{print $1 "\t" $2}' > "$cache/apps.sizes"

        # Tamaño propio y "lo que liberaría": las rutas que solo usa ese paquete.
        # Las salidas de un mismo paquete (kitty, kitty-terminfo…) cuentan como uno.
        awk -F'\t' '
            function pn(p) { sub(/^\/nix\/store\/[a-z0-9]+-/, "", p); sub(/-[0-9].*$/, "", p); return p }
            FILENAME ~ /sizes$/ { size[$1] = $2; next }
            { g = pn($1); if (!((g, $2) in pair)) { pair[g, $2] = 1; users[$2]++ }; own[g] += 0
              if ($1 == $2) own[g] += size[$2] }
            END {
                for (k in pair) { split(k, p, SUBSEP); if (users[p[2]] == 1) uniq[p[1]] += size[p[2]] }
                for (g in own) print g "\t" own[g] "\t" uniq[g] + 0
            }' "$cache/apps.sizes" "$cache/apps.reqs" > "$cache/apps.calc"
        echo "$key" > "$cache/apps.key"
    fi

    # Entradas del menú de aplicaciones: ruta del paquete → nombre, icono, .desktop
    for d in /run/current-system/sw/share/applications "/etc/profiles/per-user/$USER/share/applications" \
             "$HOME/.nix-profile/share/applications"; do
        [ -d "$d" ] || continue
        for f in "$d"/*.desktop; do
            [ -e "$f" ] || continue
            awk -v T="$(readlink -f "$f")" -v ID="$(basename "$f" .desktop)" -F= '
                /^\[/ { main = ($0 == "[Desktop Entry]"); next }
                !main { next }
                $1 == "Name" && name == "" { name = substr($0, 6) }
                $1 == "Icon" && icon == "" { icon = substr($0, 6) }
                $1 == "NoDisplay" && $2 == "true" { hide = 1 }
                $1 == "Hidden" && $2 == "true" { hide = 1 }
                END {
                    if (hide || name == "") exit
                    split(T, s, "/"); gsub(/\t/, " ", name)
                    print "/nix/store/" s[4] "\t" name "\t" icon "\t" ID
                }' "$f"
        done
    done | sort -u -k1,1 > "$cache/apps.desktop"

    config_tokens > "$cache/apps.tokens"

    awk -F'\t' '
        FILENAME ~ /tokens$/ { n[$1]++; tok[$1] = $2; loc[$1] = $3; if ($4) prot[$1] = 1; next }
        FILENAME ~ /desktop$/ { if (!($1 in dn)) { dn[$1] = $2; di[$1] = $3; did[$1] = $4 }; next }
        FILENAME ~ /calc$/ { own[$1] = $2; uniq[$1] = $3; next }
        {
            kind = $1; path = $2
            base = path; sub(/^\/nix\/store\/[a-z0-9]+-/, "", base)
            # nombre del paquete sin versión: "kate-25.08.3" → "kate"
            pname = base; sub(/-[0-9].*$/, "", pname)
            # un paquete con varias salidas: una sola fila (la que tenga icono de menú)
            if (pname in seen) { if (path in dn && !(seen[pname] in dn)) row[pname] = ""; else next }
            seen[pname] = path
            # busca el paquete en la configuración ("mpv-with-scripts" → "mpv", "gcc-wrapper" → "gcc")
            c = pname; rem = ""
            if (!(c in n)) sub(/-(with-scripts|wrapper|wrapped|unwrapped|full|bin)$/, "", c)
            if (c in n) rem = (c in prot) ? "system" : n[c] == 1 ? loc[c] ":" tok[c] : "multi"
            k[pname] = kind; nm[pname] = (path in dn ? dn[path] : pname); ic[pname] = di[path]
            rm_[pname] = rem; ds[pname] = did[path]; pt[pname] = path
        }
        END {
            for (p in seen)
                print k[p] "\t" pt[p] "\t" p "\t" nm[p] "\t" ic[p] "\t" own[p] + 0 "\t" uniq[p] + 0 "\t" rm_[p] "\t" ds[p]
        }' "$cache/apps.tokens" "$cache/apps.desktop" "$cache/apps.calc" "$cache/apps.roots"

    # Flatpak
    if command -v flatpak >/dev/null; then
        flatpak list --app --columns=application,name,size,installation 2>/dev/null | awk -F'\t' '
            function bytes(s,  v, u) {
                v = s; u = s; gsub(/[^0-9.,]/, "", v); sub(/,/, ".", v); gsub(/[0-9., ]/, "", u)
                if (u ~ /^k/) v *= 1000; else if (u ~ /^M/) v *= 1e6; else if (u ~ /^G/) v *= 1e9
                return int(v)
            }
            NF >= 4 { b = bytes($3); print "flatpak\t" $1 "\t" $1 "\t" $2 "\t" $1 "\t" b "\t" b "\t" $4 "\t" $1 }'
    fi
}

undo_dir="$cache/undo"

remove() {
    f=$1; l=$2; w=$3
    r=$(repo)
    case "$f" in "$r"/*) ;; *) echo "ERROR fuera del repo"; exit 1 ;; esac
    # Un repo de root (p. ej. /etc/nixos tras instalar) no se puede tocar desde aquí
    if [ ! -w "$f" ]; then
        echo "ERROR no puedes modificar $r (es de root). Cópialo a tu carpeta: sudo cp -r $r ~/mono-nix && sudo chown -R $USER: ~/mono-nix"
        exit 1
    fi
    # pila para deshacer: undo/N.file (copia de antes) y undo/N.path
    mkdir -p "$undo_dir"
    i=$(ls "$undo_dir" | grep -c '\.path$'); i=$((i + 1))
    awk -v L="$l" -v W="$w" '
        NR == L {
            code = $0; com = ""
            if (match($0, /#/)) { code = substr($0, 1, RSTART - 1); com = substr($0, RSTART) }
            n = split(code, t, /[ \t]+/); out = ""; found = 0; left = 0
            for (i = 1; i <= n; i++) {
                if (t[i] == W && !found) { found = 1; continue }
                if (t[i] != "") left++
            }
            if (!found) { print "ERROR" > "/dev/stderr"; exit 3 }
            if (left == 0) {
                ind = $0; sub(/[^ \t].*/, "", ind)
                print ind "# " substr($0, length(ind) + 1) "   # quitado desde Ajustes"
            } else {
                esc = W; gsub(/\./, "\\.", esc)
                line = $0
                sub("(^|[ \t])" esc "([ \t]|$)", " ", line)
                print line
            }
            next
        }
        { print }' "$f" 2>/dev/null > "$undo_dir/new" || { echo "ERROR no se encontró $w en la línea $l"; exit 1; }
    if ! nix-instantiate --parse "$undo_dir/new" >/dev/null 2>&1; then
        echo "ERROR el archivo quedaría mal; no se ha tocado"; exit 1
    fi
    cp "$f" "$undo_dir/$i.file" || { echo "ERROR no se pudo guardar la copia para deshacer"; exit 1; }
    if ! cat "$undo_dir/new" > "$f"; then
        rm -f "$undo_dir/new" "$undo_dir/$i.file"
        echo "ERROR no se pudo escribir $f"; exit 1
    fi
    printf '%s\n' "$f" > "$undo_dir/$i.path"; rm -f "$undo_dir/new"
    printf '%s\n' "$w" >> "$cache/pending"
    echo OK
}

# Desde la interfaz, los mensajes de error también van a la salida que se muestra
case "${1:-}" in apply|update|gc) [ -n "$gui" ] && exec 2>&1 ;; esac

case "${1:-}" in
    list) list ;;
    repo) repo ;;
    remove) remove "$2" "$3" "$4" ;;
    undo)   # deshace lo último que se quitó
        i=$(ls "$undo_dir" 2>/dev/null | grep -c '\.path$')
        [ "$i" -gt 0 ] || { echo "ERROR nada que deshacer"; exit 1; }
        cat "$undo_dir/$i.file" > "$(cat "$undo_dir/$i.path")"
        rm -f "$undo_dir/$i.file" "$undo_dir/$i.path"
        sed -i '$d' "$cache/pending" 2>/dev/null
        [ -s "$cache/pending" ] || rm -f "$cache/pending"
        echo OK ;;
    pending) cat "$cache/pending" 2>/dev/null ;;
    apply)
        r=$(repo)
        [ -n "$r" ] || { echo "No encuentro el flake de este equipo ($host)."; exit 1; }
        echo "Aplicando $r#$host (te pedirá la contraseña)…"; echo
        # Tras reconstruir, lo pendiente de Ajustes → Usuarios (contraseñas de
        # los usuarios nuevos, carpetas a borrar) en la misma ventana de contraseña
        if asroot sh -c 'nixos-rebuild switch --flake "$1" && { [ ! -d "$2" ] || sh "$3" root-post "$2"; }' \
            sh "$r#$host" "$cache/users" "$(dirname "$0")/mono-users.sh"; then
            rm -f "$cache/pending" "$cache/apps.key"; rm -rf "$undo_dir" "$cache/users"
            echo; echo "Listo. Ya puedes cerrar esta ventana."
        else
            echo; echo "Algo falló: mira el mensaje de arriba. Puedes deshacer desde Ajustes → Programas."
            pause; exit 1
        fi
        pause ;;
    update)
        r=$(repo)
        [ -n "$r" ] || { echo "No encuentro el flake de este equipo ($host)."; pause; exit 1; }
        if [ ! -w "$r/flake.lock" ]; then
            echo "No puedes modificar $r (es de root). Cópialo a tu carpeta y vuelve a probar:"
            echo "  sudo cp -r $r ~/mono-nix && sudo chown -R $USER: ~/mono-nix"
            pause; exit 1
        fi
        echo "Buscando versiones nuevas en $r…"; echo
        if (cd "$r" && nix flake update) && echo && echo "Aplicando (te pedirá la contraseña)…" && echo \
            && asroot nixos-rebuild switch --flake "$r#$host"; then
            rm -f "$cache/apps.key"
            echo; echo "Sistema actualizado. Si el repo es tuyo en git, guarda el flake.lock nuevo (git commit)."
        else
            echo; echo "Algo falló: mira el mensaje de arriba. El sistema sigue como estaba."
            echo "Para volver al flake.lock anterior: cd $r && git checkout flake.lock"
            pause; exit 1
        fi
        pause ;;
    gc)
        echo "Borrando versiones del sistema de hace más de 7 días (te pedirá la contraseña)…"; echo
        if asroot sh -c 'nix-collect-garbage --delete-older-than 7d && /nix/var/nix/profiles/system/bin/switch-to-configuration boot >/dev/null' \
            && nix-collect-garbage --delete-older-than 7d; then
            rm -f "$cache/apps.key"; echo; echo "Listo: espacio liberado y menú de arranque actualizado."; pause
        else
            echo; echo "Algo falló: mira el mensaje de arriba."; pause; exit 1
        fi ;;
    store)
        total=$(nix path-info --all -s 2>/dev/null | awk '{ s += $2 } END { print s + 0 }')
        cur=$(nix path-info -S /run/current-system 2>/dev/null | awk '{ print $2 }')
        gens=$(ls /nix/var/nix/profiles | grep -c '^system-[0-9]*-link$')
        echo "$total $cur $gens" ;;
    flatpak-remove)
        flatpak uninstall -y --noninteractive "--$3" "$2" >/dev/null 2>&1 && echo OK || echo "ERROR flatpak no pudo quitarlo" ;;
    profile-remove)
        name=$(nix profile list 2>/dev/null | awk -v P="$2" '/^Name:/ {n = $2} index($0, P) {print n; exit}' | sed 's/\x1b\[[0-9;]*m//g')
        [ -n "$name" ] && nix profile remove "$name" >/dev/null 2>&1 && { rm -f "$cache/apps.key"; echo OK; } || echo "ERROR nix profile no pudo quitarlo" ;;
    *) sed -n '2,15p' "$0"; exit 1 ;;
esac
