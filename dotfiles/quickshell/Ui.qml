pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Estado compartido de la interfaz (lanzador abierto, apps fijadas en el dock…)
Singleton {
    property bool launcherOpen: false
    // Página del lanzador: "apps" o "settings"
    property string launcherPage: "apps"
    onLauncherOpenChanged: if (!launcherOpen) launcherPage = "apps"

    // Sección de Ajustes a abrir ("" = la última vista); la consume SettingsPage
    property string settingsSection: ""

    function openSettings(section) {
        if (section) settingsSection = section;
        popup = "";
        launcherPage = "settings";
        launcherOpen = true;
    }

    // Menú desplegable de la barra abierto ("", "volume", "wifi", "bluetooth", "cpu", "ram", "disk", "wall")
    property string popup: ""
    property string popupScreen: ""
    property real popupX: 0

    // Abre/cierra el menú `name` debajo de `item` (un elemento de la barra)
    function togglePopup(name, item, screenName) {
        if (popup === name && popupScreen === screenName) { popup = ""; return; }
        const p = item.mapToItem(null, item.width / 2, 0);
        popupX = p.x + Theme.barSide;   // la barra empieza a barSide del borde (0 ahora)
        popupScreen = screenName;
        popup = name;
    }

    // qs ipc call panel open wifi|bluetooth|volume|cpu|ram|disk|wall · qs ipc call panel close
    IpcHandler {
        target: "panel"
        function open(name: string): void {
            const s = Quickshell.screens[0];
            popupScreen = s.name;
            // el de fondos sale bajo su botón (junto al reloj); el resto, a la derecha
            popupX = name === "wall" ? s.width / 2 - 70 : name === "tools" ? s.width - 420 : s.width - 200;
            popup = name;
        }
        function close(): void { popup = ""; }
        // qs ipc call panel settings storage  → abre Ajustes en esa sección
        function settings(section: string): void { openSettings(section); }
    }

    // ── Posición de la barra y del dock (Ajustes → Barra y reloj) ──
    readonly property string barPos: Settings.s.barPos === "bottom" ? "bottom" : "top"
    // "bar" = todo junto: las apps van dentro de la barra, como un escritorio estándar
    readonly property string dockPos: ["left", "right", "top", "bar"].indexOf(Settings.s.dockPos) >= 0
                                      ? Settings.s.dockPos : "bottom"
    readonly property bool merged: dockPos === "bar"
    // Todo junto: dónde acaba la parte izquierda de la barra (las apps van detrás)
    property real barLeftEnd: 120
    // ...y dónde empieza la derecha (las apps no pueden pasar de ahí)
    property real barRightStart: 1000
    readonly property bool dockVertical: dockPos === "left" || dockPos === "right"
    // Alto de la barra: más alta cuando lleva también las apps
    readonly property int barSize: merged ? 44 : Theme.barHeight
    // Lo que ocupan arriba y abajo (para colocar el lanzador y los desplegables)
    readonly property int dockSpan: Theme.dockSize + Theme.dockMargin * 2
    readonly property int reservedTop: (barPos === "top" ? barSize : 0) + (dockPos === "top" ? dockSpan : 0)
    readonly property int reservedBottom: (barPos === "bottom" ? barSize : 0) + (dockPos === "bottom" ? dockSpan : 0)
    readonly property int reservedLeft: dockPos === "left" ? dockSpan : 0
    readonly property int reservedRight: dockPos === "right" ? dockSpan : 0

    function setBarPos(p) { Settings.s.barPos = p; Settings.save(); }
    function setDockPos(p) { Settings.s.dockPos = p; Settings.save(); }
    // Todo junto: una sola barra abajo con las apps en medio
    function setMerged() { Settings.s.barPos = "bottom"; Settings.s.dockPos = "bar"; Settings.save(); }

    // qs ipc call layout bar top|bottom · qs ipc call layout dock bottom|left|right|top|bar
    IpcHandler {
        target: "layout"
        function bar(pos: string): void { Ui.setBarPos(pos); }
        function dock(pos: string): void { Ui.setDockPos(pos); }
    }

    // No molestar (modo de mako; el estado real se lee al arrancar)
    property bool dnd: false
    function setDnd(on) {
        dnd = on;
        Quickshell.execDetached(["makoctl", "mode", on ? "-a" : "-r", "do-not-disturb"]);
    }
    Process {
        running: true
        command: ["makoctl", "mode"]
        stdout: StdioCollector { onStreamFinished: dnd = text.split("\n").indexOf("do-not-disturb") >= 0 }
    }

    // Apps fijadas en el dock (Ajustes → Apariencia, o clic derecho en el dock/lanzador)
    readonly property var pinned: Settings.s.pinned || []

    // ── Grabación de pantalla (mono-record avisa con qs ipc call tools recording 1|0) ──
    property bool recording: false
    property real recordStart: 0
    onRecordingChanged: { recordStart = recording ? Date.now() : 0; recordSecs = 0; }
    property int recordSecs: 0
    readonly property string recordTime: Math.floor(recordSecs / 60) + ":" + String(recordSecs % 60).padStart(2, "0")
    Timer {
        running: Ui.recording
        interval: 1000
        repeat: true
        onTriggered: Ui.recordSecs = Math.round((Date.now() - Ui.recordStart) / 1000)
    }
    Process {
        running: true
        command: ["sh", "-c", 'f="${XDG_RUNTIME_DIR:-/tmp}/mono-record.pid"; [ -f "$f" ] && kill -0 "$(cat "$f")" 2>/dev/null && echo 1']
        stdout: StdioCollector { onStreamFinished: recording = text.trim() === "1" }
    }
    // Herramientas: captura, grabación, color, portapapeles
    function tool(name) {
        popup = "";
        launcherOpen = false;
        toolTimer.what = name;
        toolTimer.restart();   // que se cierre el menú antes de capturar
    }
    Timer {
        id: toolTimer
        property string what: ""
        interval: 250
        onTriggered: {
            switch (what) {
            case "shot-area": Niri.action("screenshot"); break;
            case "shot-screen": Niri.action("screenshot-screen"); break;
            case "shot-window": Niri.action("screenshot-window"); break;
            case "rec-area": Quickshell.execDetached(["mono-record", "region"]); break;
            case "rec-screen": Quickshell.execDetached(["mono-record", "screen"]); break;
            case "rec-stop": Quickshell.execDetached(["mono-record", "stop"]); break;
            case "color": Quickshell.execDetached(["mono-pick-color"]); break;
            case "overview": Niri.action("toggle-overview"); break;
            case "keys": Niri.action("show-hotkey-overlay"); break;
            }
        }
    }
    // qs ipc call tools recording 1|0 · qs ipc call tools run shot-area|rec-screen|color…
    IpcHandler {
        target: "tools"
        function recording(on: string): void { Ui.recording = on === "1" || on === "true"; }
        function run(name: string): void { Ui.tool(name); }
    }

    // ── Apps al iniciar sesión (Ajustes → Apariencia o clic derecho en el lanzador) ──
    // Solo una vez por sesión de niri, aunque Quickshell se reinicie.
    Process {
        id: autostartCheck
        command: ["sh", "-c", '[ -n "$NIRI_SOCKET" ] || exit 0; f="${XDG_RUNTIME_DIR:-/tmp}/mono-autostart-$(basename "$NIRI_SOCKET")"; [ -e "$f" ] || { touch "$f"; echo go; }']
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() === "go") autostartTimer.start()
        }
    }
    Timer {
        id: autostartTimer
        interval: 2500   // que DesktopEntries haya leído los .desktop
        onTriggered: {
            for (const id of (Settings.s.autostart || [])) {
                const e = DesktopEntries.byId(id);
                if (e) e.execute();
            }
        }
    }
    Component.onCompleted: autostartCheck.running = true

    // Busca la entrada .desktop que corresponde al app_id de una ventana
    function entryFor(appId) {
        if (!appId) return null;
        return DesktopEntries.byId(appId) || DesktopEntries.heuristicLookup(appId);
    }

    function iconFor(entry, appId) {
        const name = entry && entry.icon ? entry.icon : appId;
        if (name && name.startsWith("/")) return "file://" + name;
        return Quickshell.iconPath(name || "", "application-x-executable");
    }
}
