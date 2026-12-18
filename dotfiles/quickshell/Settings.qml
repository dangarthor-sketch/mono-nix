pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ajustes de Mono Nix (panel "Ajustes" del lanzador).
//
// Guarda lo elegido en ~/.config/mono-nix/settings.json y genera
// ~/.config/niri/mono-settings.kdl, que config.kdl incluye al final
// (include optional=true). Antes de escribirlo se valida con `niri validate`:
// si algo sale mal, se queda el archivo anterior y niri no se rompe.
// Mientras no se toque nada, el archivo no existe y manda home/niri.nix.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string stateDir: home + "/.config/mono-nix"
    readonly property string kdlPath: home + "/.config/niri/mono-settings.kdl"

    // Valores actuales (los de home/niri.nix hasta que se cambien)
    property alias s: adapter
    property string lastError: ""

    // Fondo por defecto (lo escribe home-manager desde home/niri.nix)
    readonly property string defaultWallpaper: defFile.text().trim()
    FileView { id: defFile; path: root.stateDir + "/default-wallpaper"; blockLoading: true; printErrors: false }

    FileView {
        id: file
        path: root.stateDir + "/settings.json"
        blockLoading: true
        printErrors: false
        JsonAdapter {
            id: adapter
            // Apariencia
            property int gaps: 10
            property int radius: 10
            property real inactiveOpacity: 0.88
            property bool shadows: true
            property bool animations: true
            // Touchpad y ratón
            property bool tap: true
            property bool naturalScroll: true
            property bool dwt: true
            property real touchpadSpeed: 0.0
            property real mouseSpeed: 0.0
            property bool mouseNatural: false
            // Teclado
            property string kbLayout: "es"
            property string kbVariant: ""
            property bool numlock: true
            // Pantallas: { "eDP-1": 1.25, ... }
            property var scales: ({})
            // Otros (los leen los scripts mono-wallpaper y mono-idle)
            property string wallpaper: ""
            property int idleMinutes: 15
            // Idioma de la interfaz: "auto", "es" o "en" (ver Tr.qml)
            property string uiLang: "auto"
            // Ajustes → Usuarios: que los demás vean mis programas (con mi contraseña)
            property bool shareApps: true
            // Barra y reloj
            property bool clock24: true
            property bool clockSeconds: false
            property bool clockDate: true
            property bool barStats: true
            // Posición: barra "top" o "bottom"; dock "bottom", "left", "right" o "top"
            property string barPos: "top"
            property string dockPos: "bottom"   // por defecto, barra arriba y dock flotante abajo
            // Dock: ocultarlo solo cuando hay ventanas (true) o mantenerlo siempre (false)
            property bool dockAutoHide: true
            // Luz nocturna (wlsunset): "off", "auto" (de 20:00 a 7:00) o "on"
            property string nightMode: "off"
            property int nightTemp: 4000
            // Lanzador: últimas apps abiertas (id del .desktop)
            property var recent: []
            // Dock: apps fijadas (id del .desktop sin extensión), en orden
            property var pinned: ["firefox", "spotify", "kitty",
                                  "org.kde.dolphin", "code", "md.obsidian.Obsidian"]
            // Apps que se abren solas al entrar en la sesión niri
            property var autostart: []
            // Personalización: color de acento (ver Theme.accents), tamaño del
            // texto de la interfaz (1 = normal) y tamaño del dock en píxeles
            property string accent: "nix"
            property real textScale: 1.0
            property int dockSize: 56
            // Pantallas: modo "1920x1080@60.000", giro "normal|90|180|270" y apagadas
            property var modes: ({})
            property var transforms: ({})
            property var outputsOff: ({})
        }
    }

    // Fijar/quitar una app del dock y abrirla/no al iniciar sesión
    function isPinned(id) { return (s.pinned || []).indexOf(id) >= 0; }
    function togglePin(id) {
        if (!id) return;
        s.pinned = isPinned(id) ? s.pinned.filter(x => x !== id) : (s.pinned || []).concat([id]);
        file.writeAdapter();
    }
    // Mueve una app fijada `d` puestos (−1 = a la izquierda)
    function movePin(id, d) {
        const l = (s.pinned || []).slice(), i = l.indexOf(id);
        const j = Math.max(0, Math.min(l.length - 1, i + d));
        if (i < 0 || j === i) return;
        l.splice(i, 1); l.splice(j, 0, id);
        s.pinned = l; file.writeAdapter();
    }
    function isAutostart(id) { return (s.autostart || []).indexOf(id) >= 0; }
    function toggleAutostart(id) {
        if (!id) return;
        s.autostart = isAutostart(id) ? s.autostart.filter(x => x !== id) : (s.autostart || []).concat([id]);
        file.writeAdapter();
    }
    function setOutput(map, name, value) {
        const m = Object.assign({}, s[map] || {});
        if (value === undefined || value === null || value === "" || value === false) delete m[name];
        else m[name] = value;
        s[map] = m;
        changed();
    }

    // Llamar después de cambiar algo de `s`
    function changed() {
        file.writeAdapter();
        applyTimer.restart();
    }

    function setWallpaper(path) {
        s.wallpaper = path;
        file.writeAdapter();
        txt(stateDir + "/wallpaper", path);
        Quickshell.execDetached(["mono-wallpaper"]);
    }

    // Cambios que no tocan niri (barra, luz nocturna…): solo guardar
    function save() { file.writeAdapter(); }

    // Recuerda una app abierta desde el lanzador (las 8 últimas)
    function addRecent(id) {
        if (!id) return;
        s.recent = [id].concat((s.recent || []).filter(x => x !== id)).slice(0, 8);
        file.writeAdapter();
    }

    // ── Luz nocturna ──
    // wlsunset vive mientras viva Quickshell: al cambiar algo se relanza
    readonly property var nightCommand: s.nightMode === "on"
        ? ["wlsunset", "-t", String(s.nightTemp), "-T", String(s.nightTemp + 1)]
        : ["wlsunset", "-t", String(s.nightTemp), "-T", "6500", "-S", "07:00", "-s", "20:00", "-d", "1800"]
    // wlsunset llega con modules/niri.nix (hace falta reconstruir si es nuevo)
    property bool nightAvailable: false
    Process {
        running: true
        command: ["sh", "-c", "command -v wlsunset"]
        stdout: StdioCollector { onStreamFinished: root.nightAvailable = text.trim() !== "" }
    }
    Process {
        id: night
        command: root.nightCommand
        running: false
    }
    Timer {
        id: nightRestart
        interval: 400
        onTriggered: { night.running = false; night.running = root.nightAvailable && root.s.nightMode !== "off"; }
    }
    onNightCommandChanged: nightRestart.restart()
    onNightAvailableChanged: nightRestart.restart()
    Component.onCompleted: nightRestart.restart()
    function setNight(mode) { s.nightMode = mode; file.writeAdapter(); nightRestart.restart(); }

    function setLang(l) {
        s.uiLang = l;
        file.writeAdapter();
    }

    function setIdle(min) {
        s.idleMinutes = min;
        file.writeAdapter();
        txt(stateDir + "/idle-minutes", String(min));
        Quickshell.execDetached(["mono-idle"]);
    }

    // Vuelve a lo que diga home/niri.nix (borra lo generado por este panel)
    function reset() {
        s.gaps = 10; s.radius = 10; s.inactiveOpacity = 0.88; s.shadows = true; s.animations = true;
        s.tap = true; s.naturalScroll = true; s.dwt = true; s.touchpadSpeed = 0; s.mouseSpeed = 0; s.mouseNatural = false;
        s.kbLayout = "es"; s.kbVariant = ""; s.numlock = true;
        s.scales = ({}); s.wallpaper = ""; s.idleMinutes = 15;
        s.clock24 = true; s.clockSeconds = false; s.clockDate = true; s.barStats = true;
        s.barPos = "top"; s.dockPos = "bottom"; s.dockAutoHide = true;
        s.nightMode = "off"; s.nightTemp = 4000; nightRestart.restart();
        s.accent = "nix"; s.textScale = 1.0; s.dockSize = 56;
        s.modes = ({}); s.transforms = ({}); s.outputsOff = ({});
        file.writeAdapter();
        lastError = "";
        Quickshell.execDetached(["sh", "-c",
            'cd "$HOME/.config" && rm -f niri/mono-settings.kdl mono-nix/wallpaper mono-nix/idle-minutes; mono-wallpaper & mono-idle &']);
    }

    function txt(path, content) {
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1"', "sh", path, content]);
    }

    // Agrupa los cambios de los deslizadores
    Timer {
        id: applyTimer
        interval: 350
        onTriggered: root.writeKdl()
    }

    function num(v, d) { return Number(v).toFixed(d); }
    function q(v) { return '"' + String(v).replace(/[\\"]/g, "") + '"'; }

    function buildKdl() {
        const L = [];
        L.push("// Generado por Ajustes (lanzador de Quickshell). Se sobrescribe al cambiar algo.");
        L.push("// Para volver a los valores de home/niri.nix, borra este archivo.");
        L.push("");
        L.push("layout {");
        L.push("    gaps " + Math.round(s.gaps));
        L.push("    shadow { " + (s.shadows ? "on" : "off") + "; }");
        L.push("    tab-indicator { active-color " + q(Theme.nix) + "; }");
        L.push("}");
        L.push("animations { " + (s.animations ? "on" : "off") + "; }");
        L.push("");
        L.push("window-rule {");
        L.push("    geometry-corner-radius " + Math.round(s.radius));
        L.push("}");
        L.push("window-rule {");
        L.push("    match is-active=false");
        L.push("    opacity " + num(s.inactiveOpacity, 2));
        L.push("}");
        L.push("");
        L.push("input {");
        L.push("    keyboard {");
        L.push("        xkb {");
        L.push("            layout " + q(s.kbLayout));
        L.push("            variant " + q(s.kbVariant));
        L.push("        }");
        L.push("        numlock" + (s.numlock ? "" : " false"));
        L.push("    }");
        // touchpad y mouse no se fusionan con config.kdl: van completos
        L.push("    touchpad {");
        if (s.tap) L.push("        tap");
        if (s.dwt) L.push("        dwt");
        if (s.naturalScroll) L.push("        natural-scroll");
        L.push("        accel-speed " + num(s.touchpadSpeed, 2));
        L.push("    }");
        L.push("    mouse {");
        if (s.mouseNatural) L.push("        natural-scroll");
        L.push("        accel-speed " + num(s.mouseSpeed, 2));
        L.push("    }");
        L.push("}");
        const sc = s.scales || {}, md = s.modes || {}, tf = s.transforms || {}, off = s.outputsOff || {};
        const names = Object.keys(Object.assign({}, sc, md, tf, off));
        for (const name of names) {
            L.push("");
            L.push("output " + q(name) + " {");
            if (off[name]) L.push("    off");
            if (sc[name]) L.push("    scale " + num(sc[name], 2));
            if (md[name]) L.push("    mode " + q(md[name]));
            if (tf[name] && tf[name] !== "normal") L.push("    transform " + q(tf[name]));
            L.push("}");
        }
        return L.join("\n") + "\n";
    }

    // Escribe el .kdl solo si niri lo da por bueno junto con el resto de la config
    function writeKdl() {
        // Copia config.kdl a una carpeta temporal junto al archivo nuevo (con el
        // mismo nombre, así el include lo encuentra) y valida esa copia.
        writer.command = ["sh", "-c", `
            dest="$2"
            tmp=$(mktemp -d) || exit 1
            trap 'rm -rf "$tmp"' EXIT
            cat "$(dirname "$dest")/config.kdl" > "$tmp/config.kdl"
            printf '%s' "$1" > "$tmp/$(basename "$dest")"
            if out=$(niri validate -c "$tmp/config.kdl" 2>&1); then
                cp "$tmp/$(basename "$dest")" "$dest.tmp" && mv "$dest.tmp" "$dest" && echo OK
            else
                echo "$out" | grep -iE 'error' | head -3
                exit 1
            fi
        `, "sh", buildKdl(), kdlPath];
        writer.running = true;
    }

    Process {
        id: writer
        stdout: StdioCollector {
            onStreamFinished: root.lastError = text.indexOf("OK") >= 0 ? ""
                : Tr.t("No se aplicó (niri no acepta el cambio): %1").arg(text.replace(/\x1b\[[0-9;]*m/g, "").trim())
        }
    }
}
