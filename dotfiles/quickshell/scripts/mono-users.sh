#!/bin/sh
# Ayudante de Ajustes → Usuarios (lo llama SettingsPage.qml).
#
#   mono-users.sh list                 usuarios (TSV, ver abajo)
#   mono-users.sh can                  "yes" si este usuario puede cambiar la lista (repo suyo)
#   mono-users.sh add NOMBRE "NOMBRE COMPLETO" 0|1
#                                      añade un usuario (1 = administrador); la contraseña llega por stdin
#   mono-users.sh admin NOMBRE 0|1     le da o le quita permisos de administrador
#   mono-users.sh remove NOMBRE keep|files
#                                      lo quita (files: borra también su carpeta al aplicar)
#   mono-users.sh passwd NOMBRE        cambia la contraseña ya (stdin; pide la de administrador)
#   mono-users.sh pending              cambios por aplicar: "add|admin|remove NOMBRE [valor]"
#   mono-users.sh discard              deshace todos los cambios sin aplicar
#   mono-users.sh root-post CARPETA    (como root, lo llama mono-apps.sh apply tras reconstruir)
#                                      pone las contraseñas nuevas y borra las carpetas pedidas
#
# Los usuarios viven en hosts/<equipo>/users.json del flake (modules/users.nix);
# se aplican con «Aplicar cambios» (mono-apps.sh apply). Las contraseñas no van
# al repo: se guardan cifradas (mkpasswd) en la caché hasta aplicar.
#
# Salida de `list` (tabuladores):
#   nombre  nombre-completo  admin(0/1)  gestionado(0/1)  principal(0/1)  estado(ok|new|remove)

set -u
umask 077
cache="${XDG_CACHE_HOME:-$HOME/.cache}/mono-nix"
pend="$cache/users"
host=$(hostname)

repo() {
    for d in "${MONO_NIX_REPO:-}" "$HOME/nixos-config" "$HOME/mono-nix" /etc/nixos; do
        [ -n "$d" ] && [ -f "$d/flake.nix" ] && grep -q "mkHost \"$host\"" "$d/flake.nix" && { echo "$d"; return; }
    done
}
r=$(repo)
file="${r:+$r/hosts/$host/users.json}"

asroot() {
    if command -v run0 >/dev/null; then run0 "$(command -v env)" PATH="$PATH" HOME=/root "$@" </dev/null
    else pkexec "$(command -v env)" PATH="$PATH" HOME=/root "$@"; fi
}

valid_name() { printf '%s' "$1" | grep -Eq '^[a-z_][a-z0-9_-]{0,31}$'; }
die() { echo "ERROR $*"; exit 1; }

json() { if [ -n "$file" ] && [ -f "$file" ]; then cat "$file"; else echo '[]'; fi; }

# Escribe la lista nueva (stdin) guardando antes una copia para «Descartar»
write_json() {
    [ -n "$r" ] || die "no encuentro el flake de este equipo"
    [ -w "$r" ] || die "no puedes modificar $r (es de otro usuario)"
    mkdir -p "$pend" "$(dirname "$file")"
    [ -f "$pend/orig.json" ] || json > "$pend/orig.json"
    new=$(jq --indent 2 .) || die "no se pudo escribir la lista"
    printf '%s\n' "$new" > "$file.tmp" && mv "$file.tmp" "$file" || die "no se pudo escribir $file"
    chmod 644 "$file"
    # El flake solo ve los archivos que git conoce
    git -C "$r" ls-files --error-unmatch "$file" >/dev/null 2>&1 || git -C "$r" add "$file" 2>/dev/null
}

# Contraseña de stdin → hash (no se guarda en claro)
read_hash() {
    IFS= read -r pw || pw=""
    [ ${#pw} -ge 1 ] || die "la contraseña está vacía"
    printf '%s\n' "$pw" | mkpasswd -m yescrypt -s 2>/dev/null || printf '%s\n' "$pw" | mkpasswd -m sha-512 -s
}

note() {   # apunta un cambio pendiente (sustituye los anteriores del mismo usuario y tipo)
    mkdir -p "$pend"
    { grep -v "^$1 $2\( \|$\)" "$pend/changes" 2>/dev/null; echo "$*"; } > "$pend/changes.tmp"
    mv "$pend/changes.tmp" "$pend/changes"
}

case "${1:-}" in
    can) [ -n "$r" ] && [ -w "$r" ] && echo yes || echo no ;;

    list)
        main=$( [ -n "$r" ] && stat -c %U "$r" 2>/dev/null )
        managed=$(json | jq -r '.[] | [.name, (.description // ""), (if .admin then 1 else 0 end)] | @tsv')
        removing=$(grep '^remove ' "$pend/changes" 2>/dev/null | cut -d' ' -f2)
        # Los que ya existen (personas: uid 1000+ y con shell de verdad)
        getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 && $7 !~ /(nologin|false)$/ { print $1 "\t" $5 }' |
        while IFS='	' read -r n full; do
            full=${full%%,*}
            m=$(printf '%s\n' "$managed" | awk -F'\t' -v N="$n" '$1 == N { print; exit }')
            if [ -n "$m" ]; then
                adm=$(printf '%s' "$m" | cut -f3); g=1
                d=$(printf '%s' "$m" | cut -f2); [ -n "$d" ] && full=$d
            else
                id -nG "$n" 2>/dev/null | tr ' ' '\n' | grep -qx wheel && adm=1 || adm=0; g=0
            fi
            st=ok; printf '%s\n' "$removing" | grep -qx "$n" && st=remove
            printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$n" "${full:-$n}" "$adm" "$g" "$([ "$n" = "$main" ] && echo 1 || echo 0)" "$st"
        done
        # Los añadidos que aún no existen
        printf '%s\n' "$managed" | while IFS='	' read -r n d a; do
            [ -n "$n" ] && ! getent passwd "$n" >/dev/null && printf '%s\t%s\t%s\t1\t0\tnew\n' "$n" "${d:-$n}" "$a"
        done ;;

    add)
        n=${2:-}; full=$(printf '%s' "${3:-}" | tr -d ':\t\n\\"'); adm=${4:-0}
        valid_name "$n" || die "nombre de usuario no válido: solo minúsculas, números, - y _ (sin espacios ni tildes)"
        getent passwd "$n" >/dev/null && die "ya existe un usuario «$n»"
        json | jq -e --arg n "$n" 'any(.[]; .name == $n)' >/dev/null && die "ya existe un usuario «$n»"
        h=$(read_hash) || exit 1
        json | jq --arg n "$n" --arg d "$full" --argjson a "$([ "$adm" = 1 ] && echo true || echo false)" \
            '. + [{ name: $n, description: $d, admin: $a }]' | write_json || exit 1
        printf '%s:%s\n' "$n" "$h" > "$pend/$n.pw"
        note add "$n"; echo OK ;;

    admin)
        n=${2:-}; valid_name "$n" || die "usuario no válido"
        json | jq -e --arg n "$n" 'any(.[]; .name == $n)' >/dev/null || die "«$n» no se creó desde Ajustes: cámbialo en la configuración"
        json | jq --arg n "$n" --argjson a "$([ "${3:-0}" = 1 ] && echo true || echo false)" \
            'map(if .name == $n then .admin = $a else . end)' | write_json || exit 1
        note admin "$n" "${3:-0}"; echo OK ;;

    remove)
        n=${2:-}; valid_name "$n" || die "usuario no válido"
        [ "$n" = "$USER" ] && die "no puedes quitarte a ti mismo"
        json | jq -e --arg n "$n" 'any(.[]; .name == $n)' >/dev/null || die "«$n» no se creó desde Ajustes: quítalo de la configuración"
        json | jq --arg n "$n" 'map(select(.name != $n))' | write_json || exit 1
        if getent passwd "$n" >/dev/null; then
            rm -f "$pend/$n.delhome"; [ "${3:-keep}" = files ] && : > "$pend/$n.delhome"
            note remove "$n" "${3:-keep}"
        else   # aún no existía: basta con olvidarlo
            rm -f "$pend/$n.pw"
            grep -v "^add $n\$\|^admin $n " "$pend/changes" > "$pend/changes.tmp" 2>/dev/null; mv "$pend/changes.tmp" "$pend/changes"
            [ -s "$pend/changes" ] || rm -rf "$pend"
        fi
        echo OK ;;

    passwd)
        n=${2:-}; valid_name "$n" || die "usuario no válido"
        if ! getent passwd "$n" >/dev/null; then   # aún sin crear: se cambia la que se pondrá
            [ -f "$pend/$n.pw" ] || die "no existe «$n»"
            h=$(read_hash) || exit 1; printf '%s:%s\n' "$n" "$h" > "$pend/$n.pw"; echo OK; exit
        fi
        h=$(read_hash) || exit 1
        t=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/mono-pw.XXXXXX"); printf '%s:%s\n' "$n" "$h" > "$t"
        if asroot sh -c 'chpasswd -e < "$1"' sh "$t" >/dev/null 2>&1; then rm -f "$t"; echo OK
        else rm -f "$t"; die "no se pudo cambiar (¿contraseña de administrador cancelada?)"; fi ;;

    pending) cat "$pend/changes" 2>/dev/null ;;

    discard)
        [ -f "$pend/orig.json" ] && [ -n "$file" ] && cat "$pend/orig.json" > "$file"
        rm -rf "$pend"; echo OK ;;

    root-post)   # como root, tras nixos-rebuild switch
        d=${2:-}; [ -d "$d" ] || exit 0
        for f in "$d"/*.pw; do
            [ -e "$f" ] || continue
            n=$(basename "$f" .pw); valid_name "$n" || continue
            getent passwd "$n" >/dev/null && chpasswd -e < "$f" && echo "Contraseña puesta para $n."
        done
        for f in "$d"/*.delhome; do
            [ -e "$f" ] || continue
            n=$(basename "$f" .delhome); valid_name "$n" || continue
            # solo si ya no existe (y nunca nada fuera de /home)
            if ! getent passwd "$n" >/dev/null && [ -d "/home/$n" ]; then
                rm -rf --one-file-system "/home/$n" "/var/lib/mono-nix/shared/$n" && echo "Borrada la carpeta de $n."
            fi
        done ;;

    *) sed -n '2,20p' "$0"; exit 1 ;;
esac
