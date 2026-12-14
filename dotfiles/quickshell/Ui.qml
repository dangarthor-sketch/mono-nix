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

    // "Asomar" barra y dock aunque una ventana ocupe toda la pantalla
    // (los dos Shift a la vez, atajo de niri). Se esconden solos a los 4 s;
    // si el ratón está encima siguen visibles por su propio hover.
    property bool peek: false
    onPeekChanged: if (peek) peekTimer.restart(); else peekTimer.stop()
    Timer { id: peekTimer; interval: 4000; onTriggered: peek = false }

    // qs ipc call docks peek (alterna) · show · hide
    IpcHandler {
        target: "docks"
        function peek(): void { Ui.peek = !Ui.peek; }
        function show(): void { Ui.peek = true; peekTimer.restart(); }
        function hide(): void { Ui.peek = false; }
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
