pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Fondos de pantalla: los del repo y los de la carpeta de imágenes y de vídeos
// del usuario (las de ~/.config/user-dirs.dirs: ~/Imágenes y ~/Vídeos en español,
// ~/Pictures y ~/Videos en inglés), en la subcarpeta Fondos (Wallpapers si el
// sistema no está en español).
// Los vídeos (y GIF) son fondos animados: los pone mono-wallpaper con mpvpaper.
// También la «Imagen del día» de Firefox/Wikimedia (la baja mono-potd).
// Sus miniaturas se generan con ffmpegthumbnailer en ~/.cache/mono-nix/thumbs.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property bool spanish: (Quickshell.env("LANG") || "").startsWith("es")
    readonly property string sub: spanish ? "Fondos" : "Wallpapers"
    // Se corrigen al leer user-dirs.dirs (ver lister)
    property string picturesDir: home + (spanish ? "/Imágenes/" : "/Pictures/") + sub
    property string videosDir: home + (spanish ? "/Vídeos/" : "/Videos/") + sub
    // Para mostrarlas en los textos: ~/Imágenes/Fondos
    function short(p) { return p.startsWith(home + "/") ? "~" + p.slice(home.length) : p; }

    property var all: []          // [{ path, name, video, thumb }]
    property bool loading: false
    property bool canAnimate: true   // hay mpvpaper (llega al reconstruir)

    readonly property var images: all.filter(w => !w.video)
    readonly property var videos: all.filter(w => w.video)

    function isVideo(p) { return /\.(mp4|webm|mkv|mov|avi|gif)$/i.test(p); }

    // El fondo que está puesto ahora
    readonly property string current: Settings.s.wallpaper !== "" ? Settings.s.wallpaper : Settings.defaultWallpaper
    function isCurrent(p) {
        return Settings.s.wallpaper !== "" ? Settings.s.wallpaper === p
            : p.split("/").pop() === Settings.defaultWallpaper.split("/").pop();
    }

    function refresh() {
        if (lister.running) return;
        loading = true;
        lister.running = true;
    }

    // ruta \t miniatura (vacía en imágenes: se usa la propia imagen)
    Process {
        id: lister
        command: ["sh", "-c", `
            repo=$(dirname "$(cat "$HOME/.config/mono-nix/default-wallpaper" 2>/dev/null)")
            # «Imagen del día» que baja mono-potd
            potd="\${XDG_CACHE_HOME:-$HOME/.cache}/mono-nix/potd"
            thumbs="\${XDG_CACHE_HOME:-$HOME/.cache}/mono-nix/thumbs"
            # Carpetas de imágenes y vídeos del usuario (según su idioma)
            [ -f "$HOME/.config/user-dirs.dirs" ] && . "$HOME/.config/user-dirs.dirs"
            set -- "\${XDG_PICTURES_DIR:-\${1%/*}}/$3" "\${XDG_VIDEOS_DIR:-\${2%/*}}/$3"
            mkdir -p "$1" "$2" "$thumbs"
            printf '#dirs\t%s\t%s\n' "$1" "$2"
            # mpvpaper va dentro de mono-wallpaper (con su ruta del store), no en el PATH
            grep -q mpvpaper "$(command -v mono-wallpaper)" 2>/dev/null && echo "#anim" || echo "#noanim"
            find "$repo" "$1" "$2" "$potd" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \\
                -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \\
                -o -iname '*.avi' -o -iname '*.gif' \\) ! -iname '*lock*' ! -name 'new.*' 2>/dev/null | sort | while read -r f; do
                case "$(printf '%s' "$f" | tr 'A-Z' 'a-z')" in
                    *.mp4|*.webm|*.mkv|*.mov|*.avi|*.gif)
                        t="$thumbs/$(printf '%s' "$f" | md5sum | cut -c1-16).jpg"
                        [ -s "$t" ] || ffmpegthumbnailer -i "$f" -o "$t" -s 320 -t 10% >/dev/null 2>&1
                        [ -s "$t" ] || t=""
                        printf '%s\\t%s\\n' "$f" "$t" ;;
                    *) printf '%s\\t\\n' "$f" ;;
                esac
            done`, "sh", root.picturesDir, root.videosDir, root.sub]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = [];
                for (const l of text.split("\n")) {
                    if (l === "#anim") { root.canAnimate = true; continue; }
                    if (l === "#noanim") { root.canAnimate = false; continue; }
                    if (l.startsWith("#dirs\t")) {
                        const d = l.split("\t");
                        root.picturesDir = d[1]; root.videosDir = d[2];
                        continue;
                    }
                    const f = l.split("\t");
                    if (f[0] === "") continue;
                    rows.push({ path: f[0], name: f[0].endsWith("/potd/imagen-del-dia.jpg") ? Tr.t("Imagen del día")
                                    : f[0].split("/").pop().replace(/\.[^.]+$/, ""),
                                video: root.isVideo(f[0]), thumb: f[1] || "" });
                }
                root.all = rows;
                root.loading = false;
            }
        }
    }

    function set(p) { Settings.setWallpaper(p); }
}
