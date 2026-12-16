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
            popupX = name === "wall" ? s.width / 2 - 70 : s.width - 200;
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

    // Apps fijadas en el dock (id del .desktop sin la extensión)
    readonly property var pinned: [
        "brave-browser",
        "spotify",
        "kitty",
        "org.kde.dolphin",
        "code",
        "md.obsidian.Obsidian"
    ]

    // Busca la entrada .desktop que corresponde al app_id de una ventana
    function entryFor(appId) {
        if (!appId) return null;
        return DesktopEntries.byId(appId) || DesktopEntries.heuristicLookup(appId);
    }

    function iconFor(entry, appId) {
        const name = entry && entry.icon ? entry.icon : appId;
        return Quickshell.iconPath(name || "", "application-x-executable");
    }
}
