#!/bin/sh
# Busca actualizaciones del sistema (entradas del flake: nixpkgs, home-manager…),
# del kernel, del repo en GitHub (git) y de las apps Flatpak. Solo mira: al
# final ofrece actualizar, y no toca nada si no se elige.
#
# Lo abre niri al entrar en la sesión, en cuanto hay internet, en una ventana
# en el último escritorio (mono-updates-window, home/niri.nix). En Plasma, igual
# con un autostart y una regla de KWin (home/kde.nix). También: Ajustes →
# Sistema → Buscar actualizaciones (niri) o «Buscar actualizaciones» en el menú.
set -u
case "${LANG:-}" in es*) es=1 ;; *) es= ;; esac
t() { if [ -n "$es" ]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
here=$(cd "$(dirname "$0")" && pwd)
apps="$here/mono-apps.sh"
host=$(hostname)

E=$(printf '\033')
B="$E[1;38;2;126;186;228m"; D="$E[38;2;140;140;140m"; G="$E[38;2;155;209;106m"
Y="$E[38;2;242;209;107m"; RED="$E[38;2;255;59;48m"; N="$E[0m"
title() { printf '\n%s%s%s\n' "$B" "$1" "$N"; }
ok()    { printf '  %s✓%s %s\n' "$G" "$N" "$1"; }
new()   { printf '  %s↑%s %s\n' "$Y" "$N" "$1"; }
info()  { printf '  %s%s%s\n' "$D" "$1" "$N"; }
short() { case "$1" in "$HOME"/*) printf '~%s' "${1#"$HOME"}" ;; *) printf '%s' "$1" ;; esac; }
day()   { date -d "@$1" +%d/%m/%Y 2>/dev/null; }

if ! command -v jq >/dev/null; then
    printf '%s%s%s\n' "$RED" "$(t 'Falta jq: reconstruye el sistema.' 'jq is missing: rebuild the system.')" "$N"
    read -r _; exit 1
fi

printf '%s  Mono Nix · %s%s\n' "$B" "$(t 'Buscar actualizaciones' 'Checking for updates')" "$N"
info "$(date '+%d/%m/%Y %H:%M') · $host"

r=$(sh "$apps" repo)
sys=0; fp=0; behind=0; nixrev=""; kernmsg=""

check() {
    if [ -z "$r" ] || [ ! -f "$r/flake.lock" ]; then
        title "$(t 'Sistema' 'System')"
        info "$(t "No encuentro el flake de este equipo ($host)." "Can't find this machine's flake ($host).")"
        return
    fi
    lock="$r/flake.lock"

    # ── Entradas del flake: lo fijado en flake.lock frente a lo último en GitHub ──
    title "$(t 'Sistema' 'System') · $(short "$r")/flake.lock"
    for n in $(jq -r '.nodes.root.inputs | to_entries[] | select(.value | type == "string") | .value' "$lock"); do
        eval "$(jq -r --arg n "$n" '.nodes[$n] | @sh "typ=\(.original.type) owner=\(.original.owner // "") name=\(.original.repo // "") ref=\(.original.ref // "") rev=\(.locked.rev // "") lm=\(.locked.lastModified // 0)"' "$lock")"
        if [ "$typ" != github ]; then info "$n: $(t 'no se puede comprobar' "can't be checked") ($typ)"; continue; fi
        if [ -n "$ref" ]; then q="refs/heads/$ref"; else q=HEAD; fi
        newrev=$(timeout 30 git ls-remote "https://github.com/$owner/$name" "$q" 2>/dev/null | head -n1 | cut -f1)
        if [ -z "$newrev" ]; then
            info "$n: $(t 'sin respuesta de GitHub' 'no answer from GitHub')"
        elif [ "$newrev" = "$rev" ]; then
            ok "$n ${D}$(t 'al día' 'up to date') ($(day "$lm"))$N"
        else
            new "$n: $(t 'versión nueva' 'new version') ${D}($(t 'la tuya es del' 'yours is from') $(day "$lm"))$N"
            sys=$((sys + 1))
            [ "$n" = nixpkgs ] && nixrev=$newrev
        fi
    done

    # ── Kernel: el de nixpkgs (el nuevo si lo hay) frente al que está en marcha ──
    title "Kernel"
    cur=$(uname -r | cut -d- -f1)
    series=$(printf '%s' "$cur" | cut -d. -f1-2)
    src=${nixrev:-$(jq -r '.nodes.nixpkgs.locked.rev // empty' "$lock")}
    json=$(timeout 30 curl -fsSL "https://raw.githubusercontent.com/NixOS/nixpkgs/$src/pkgs/os-specific/linux/kernel/kernels-org.json" 2>/dev/null)
    if [ -z "$json" ]; then
        info "$(t 'No se pudo consultar.' 'Could not check.')"
    else
        avail=$(printf '%s' "$json" | jq -r --arg s "$series" '.[$s].version // empty')
        # Serie retirada: pasará a la más nueva
        [ -n "$avail" ] || avail=$(printf '%s' "$json" | jq -r 'to_entries | map(select(.key != "testing")) | sort_by(.key | split(".") | map(tonumber)) | last.value.version')
        if [ "$avail" = "$cur" ]; then
            ok "Linux $cur ${D}$(t 'al día' 'up to date')$N"
        elif [ -n "$nixrev" ]; then
            new "Linux $cur → $avail ${D}($(t 'llega al actualizar el sistema' 'comes with the system update'))$N"
            kernmsg="Linux $cur → $avail"
        else
            new "Linux $cur → $avail ${D}($(t 'ya instalado: reinicia para usarlo' 'already installed: restart to use it'))$N"
            kernmsg="Linux $avail ($(t 'reinicia' 'restart'))"
        fi
    fi

    # ── Git: ¿hay cambios en GitHub (p. ej. desde otro equipo) sin traer? ──
    if [ -d "$r/.git" ]; then
        title "Git · $(short "$r")"
        if timeout 60 git -C "$r" fetch -q 2>/dev/null; then
            behind=$(git -C "$r" rev-list --count 'HEAD..@{u}' 2>/dev/null || echo 0)
            ahead=$(git -C "$r" rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0)
            if [ "$behind" -gt 0 ]; then new "$behind $(t 'cambios nuevos en GitHub sin traer' 'new commits on GitHub not pulled yet')"
            else ok "$(t 'Al día con GitHub' 'In sync with GitHub')"; fi
            [ "$ahead" -gt 0 ] && info "$ahead $(t 'commits tuyos sin subir (git push)' 'local commits not pushed (git push)')"
            [ -n "$(git -C "$r" status --porcelain 2>/dev/null)" ] && info "$(t 'Hay cambios sin guardar en git' 'There are uncommitted changes')"
        else
            info "$(t 'No se pudo conectar con el remoto.' 'Could not reach the remote.')"
        fi
    fi
}
check

# ── Flatpak ──
fplist=""
if command -v flatpak >/dev/null && [ -n "$(flatpak list --app --columns=application 2>/dev/null)" ]; then
    title "Flatpak"
    fplist=$(timeout 90 flatpak remote-ls --updates --app --columns=application 2>/dev/null | sort -u)
    fp=$(printf '%s' "$fplist" | grep -c .)
    if [ "$fp" -gt 0 ]; then
        new "$fp $(t 'apps con actualización' 'apps with updates')"
        printf '%s\n' "$fplist" | sed "s/^/      $D/; s/\$/$N/"
    else
        ok "$(t 'Todas al día' 'All up to date')"
    fi
fi

total=$((sys + fp + behind))
echo
if [ "$total" -eq 0 ] && [ -z "$kernmsg" ]; then
    printf '%s%s%s %s\n' "$G" "✓" "$N" "$(t 'Todo al día. Esta ventana se cierra sola en 15 s (Intro = ya).' 'Everything is up to date. This window closes in 15 s (Enter = now).')"
    read -r -t 15 _ 2>/dev/null
    exit 0
fi

# Aviso (la ventana está en otro escritorio)
summary=""
[ "$sys" -gt 0 ] && summary="$summary$(t 'sistema' 'system') ($sys) · "
[ -n "$kernmsg" ] && summary="$summary$kernmsg · "
[ "$behind" -gt 0 ] && summary="${summary}git ($behind) · "
[ "$fp" -gt 0 ] && summary="${summary}Flatpak ($fp) · "
summary=${summary% · }
if [ -t 0 ] && command -v notify-send >/dev/null; then
    (act=$(notify-send -a "Mono Nix" -i system-software-update -t 30000 -A show="$(t 'Ver' 'Show')" \
        "$(t 'Hay actualizaciones' 'Updates available')" "$summary")
     [ "$act" = show ] || exit 0
     if [ -n "${NIRI_SOCKET:-}" ] && command -v niri >/dev/null; then
         niri msg action focus-window --id "$(niri msg -j windows | jq -r '.[] | select(.app_id == "mono-updates") | .id' | head -n1)"
     elif command -v kdotool >/dev/null; then
         kdotool search --class '^mono-updates$' windowactivate
     fi) >/dev/null 2>&1 &
fi

# ── Qué hacer ──
pull_repo() {
    echo; echo "$(t 'Trayendo cambios de GitHub…' 'Pulling from GitHub…')"
    git -C "$r" pull --rebase --autostash && behind=0
}
update_system() {
    echo
    MONO_GUI= sh "$apps" update || return
    sys=0
    # Guardar el flake.lock nuevo en git (y subirlo), si el repo es tuyo
    if [ -d "$r/.git" ] && [ -n "$(git -C "$r" status --porcelain flake.lock 2>/dev/null)" ]; then
        printf '%s ' "$(t '¿Guardar el flake.lock nuevo en git y subirlo? [s/N]' 'Commit the new flake.lock and push it? [y/N]')"
        read -r ans
        case "$ans" in s|S|y|Y)
            git -C "$r" add flake.lock && git -C "$r" commit -q -m "$(t 'Actualizar flake.lock' 'Update flake.lock')" \
                && git -C "$r" push -q && echo "$(t 'Guardado y subido.' 'Committed and pushed.')" ;;
        esac
    fi
}
update_flatpak() { echo; flatpak update -y && fp=0; }

while :; do
    echo
    printf '%s%s%s\n' "$B" "$(t '¿Qué quieres hacer?' 'What do you want to do?')" "$N"
    [ "$behind" -gt 0 ] && echo "  1) $(t 'Traer los cambios de GitHub (git pull)' 'Pull the changes from GitHub (git pull)')"
    [ "$sys" -gt 0 ] && echo "  2) $(t 'Actualizar el sistema (pide la contraseña)' 'Update the system (asks for your password)')"
    [ "$fp" -gt 0 ] && echo "  3) $(t 'Actualizar las apps Flatpak' 'Update the Flatpak apps')"
    cats=0; for v in "$sys" "$fp" "$behind"; do [ "$v" -gt 0 ] && cats=$((cats + 1)); done
    [ "$cats" -gt 1 ] && echo "  4) $(t 'Todo lo anterior' 'All of the above')"
    echo "  $(t 'Intro) Cerrar' 'Enter) Close')"
    printf '> '
    read -r c || exit 0
    case "$c" in
        1) [ "$behind" -gt 0 ] && pull_repo ;;
        2) [ "$sys" -gt 0 ] && update_system ;;
        3) [ "$fp" -gt 0 ] && update_flatpak ;;
        4) [ "$behind" -gt 0 ] && pull_repo; [ "$sys" -gt 0 ] && update_system; [ "$fp" -gt 0 ] && update_flatpak ;;
        "") exit 0 ;;
    esac
    [ $((sys + fp + behind)) -eq 0 ] && { echo; echo "$(t 'Hecho. Pulsa Intro para cerrar.' 'Done. Press Enter to close.')"; read -r _; exit 0; }
done
