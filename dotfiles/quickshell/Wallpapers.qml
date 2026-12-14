pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Fondos de pantalla: los del repo y los de ~/Imágenes/Fondos y ~/Vídeos/Fondos.
// Los vídeos (y GIF) son fondos animados: los pone mono-wallpaper con mpvpaper.
// Sus miniaturas se generan con ffmpegthumbnailer en ~/.cache/mono-nix/thumbs.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string picturesDir: home + "/Imágenes/Fondos"
    readonly property string videosDir: home + "/Vídeos/Fondos"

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
            thumbs="\${XDG_CACHE_HOME:-$HOME/.cache}/mono-nix/thumbs"
            mkdir -p "$1" "$2" "$thumbs"
            # mpvpaper va dentro de mono-wallpaper (con su ruta del store), no en el PATH
            grep -q mpvpaper "$(command -v mono-wallpaper)" 2>/dev/null && echo "#anim" || echo "#noanim"
            find "$repo" "$1" "$2" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \\
                -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \\
                -o -iname '*.avi' -o -iname '*.gif' \\) ! -iname '*lock*' 2>/dev/null | sort | while read -r f; do
                case "$(printf '%s' "$f" | tr 'A-Z' 'a-z')" in
                    *.mp4|*.webm|*.mkv|*.mov|*.avi|*.gif)
                        t="$thumbs/$(printf '%s' "$f" | md5sum | cut -c1-16).jpg"
                        [ -s "$t" ] || ffmpegthumbnailer -i "$f" -o "$t" -s 320 -t 10% >/dev/null 2>&1
                        [ -s "$t" ] || t=""
                        printf '%s\\t%s\\n' "$f" "$t" ;;
                    *) printf '%s\\t\\n' "$f" ;;
                esac
            done`, "sh", root.picturesDir, root.videosDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = [];
                for (const l of text.split("\n")) {
                    if (l === "#anim") { root.canAnimate = true; continue; }
                    if (l === "#noanim") { root.canAnimate = false; continue; }
                    const f = l.split("\t");
                    if (f[0] === "") continue;
                    rows.push({ path: f[0], name: f[0].split("/").pop().replace(/\.[^.]+$/, ""),
                                video: root.isVideo(f[0]), thumb: f[1] || "" });
                }
                root.all = rows;
                root.loading = false;
            }
        }
    }

    function set(p) { Settings.setWallpaper(p); }

    // ── ¿Es claro el fondo? ──
    // Brillo medio (0–1) de todo el fondo. Con fondo claro, la barra y el dock
    // se vuelven transparentes (cristal); con fondo oscuro, sólidos.
    // Sin ImageMagick se quedan sólidos.
    property real luma: 0
    readonly property bool light: luma > 0.35
    onCurrentChanged: lumaProc.measure()
    Component.onCompleted: lumaProc.measure()

    Process {
        id: lumaProc
        function measure() {
            if (root.current === "") return;
            running = false;
            command = ["sh", "-c", `
                f="$1"
                command -v magick >/dev/null || exit 0
                case "$(printf '%s' "$f" | tr 'A-Z' 'a-z')" in
                    *.mp4|*.webm|*.mkv|*.mov|*.avi|*.gif)
                        t="\${XDG_RUNTIME_DIR:-/tmp}/mono-wall-luma.jpg"
                        ffmpegthumbnailer -i "$f" -o "$t" -s 320 -t 10% >/dev/null 2>&1 || exit 0
                        f="$t" ;;
                esac
                magick "$f[0]" -resize 160x90! -colorspace Gray -format '%[fx:mean]' info: 2>/dev/null`,
                "sh", root.current];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const v = Number(text.trim());
                root.luma = text.trim() !== "" && !isNaN(v) ? v : 0;
            }
        }
    }
}
