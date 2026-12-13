import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// Menú de inicio al estilo KDE (Kickoff) / Windows, encima del dock.
// Super+Espacio / Super+D, el botón del dock o el de la barra.
PanelWindow {
    id: menu

    // Abrir en la pantalla que tiene el foco en niri
    screen: {
        const ws = Niri.workspaces.find(w => w.is_focused);
        return Quickshell.screens.find(s => ws && s.name === ws.output) || Quickshell.screens[0];
    }
    visible: Ui.launcherOpen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    IpcHandler {
        target: "launcher"
        function toggle(): void { Ui.launcherOpen = !Ui.launcherOpen; }
        function open(): void { Ui.launcherOpen = true; }
        function close(): void { Ui.launcherOpen = false; }
        function settings(): void { Ui.openSettings(); }
    }

    // ── Datos ──
    readonly property string userName: Quickshell.env("USER") || ""
    property string fullName: userName

    Process {
        running: true
        command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "") menu.fullName = text.trim()
        }
    }

    // Categorías (freedesktop → nombre, icono)
    readonly property var categoryDefs: [
        { key: "fav",   name: Tr.t("Favoritos"), icon: "\u{F04CE}", cats: [] },
        { key: "all",   name: Tr.t("Todas"), icon: "\u{F0570}", cats: [] },
        { key: "net",   name: "Internet",     icon: "\u{F059F}", cats: ["Network", "WebBrowser", "Email", "Chat"] },
        { key: "media", name: "Multimedia",   icon: "\u{F075A}", cats: ["AudioVideo", "Audio", "Video", "Music"] },
        { key: "gfx",   name: Tr.t("Gráficos"), icon: "\u{F02E9}", cats: ["Graphics"] },
        { key: "office",name: Tr.t("Oficina"), icon: "\u{F0219}", cats: ["Office"] },
        { key: "dev",   name: Tr.t("Desarrollo"), icon: "\u{F0169}", cats: ["Development"] },
        { key: "game",  name: Tr.t("Juegos"), icon: "\u{F0297}", cats: ["Game"] },
        { key: "edu",   name: Tr.t("Educación"), icon: "\u{F0474}", cats: ["Education", "Science"] },
        { key: "util",  name: Tr.t("Utilidades"), icon: "\u{F05B7}", cats: ["Utility", "Accessibility"] },
        { key: "sys",   name: Tr.t("Sistema"), icon: "\u{F0493}", cats: ["System", "Settings"] },
        { key: "other", name: Tr.t("Otras"), icon: "\u{F01D8}", cats: [] }
    ]

    readonly property var allApps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .slice()
        .sort((a, b) => a.name.localeCompare(b.name))

    function categoryOf(e) {
        const c = e.categories || [];
        for (const d of categoryDefs)
            if (d.cats.length && d.cats.some(x => c.includes(x))) return d.key;
        return "other";
    }

    readonly property var byCategory: {
        const m = {};
        for (const e of allApps) {
            const k = categoryOf(e);
            (m[k] = m[k] || []).push(e);
        }
        return m;
    }

    readonly property var favorites: {
        DesktopEntries.applications.values;
        return Ui.pinned.map(id => DesktopEntries.byId(id)).filter(e => e);
    }

    // Solo las categorías que tienen apps
    readonly property var categories: categoryDefs.filter(d =>
        d.key === "fav" || d.key === "all" || (byCategory[d.key] || []).length > 0)

    property string category: "fav"
    readonly property string query: search.text.trim().toLowerCase()
    readonly property bool gridMode: query === "" && category === "fav"

    readonly property var results: {
        if (query !== "") {
            const scored = [];
            for (const e of allApps) {
                const name = e.name.toLowerCase();
                let s = -1;
                if (name.startsWith(query)) s = 0;
                else if (name.split(/\s+/).some(w => w.startsWith(query))) s = 1;
                else if (name.includes(query)) s = 2;
                else if ((e.genericName || "").toLowerCase().includes(query)
                         || (e.keywords || []).some(k => k.toLowerCase().includes(query))
                         || (e.comment || "").toLowerCase().includes(query)
                         || e.id.toLowerCase().includes(query)) s = 3;
                if (s >= 0) scored.push({ e: e, s: s });
            }
            return scored.sort((a, b) => a.s - b.s).map(x => x.e);
        }
        if (category === "fav") return favorites;
        if (category === "all") return allApps;
        return byCategory[category] || [];
    }

    readonly property var view: gridMode ? grid : list

    function launch(e) {
        if (!e) return;
        Ui.launcherOpen = false;
        e.execute();
    }

    function power(cmd) {
        Ui.launcherOpen = false;
        if (cmd === "logout") Niri.action("quit", "--skip-confirmation");
        else Quickshell.execDetached(["systemctl", cmd]);
    }

    onVisibleChanged: {
        if (visible) {
            search.text = "";
            if (Ui.launcherPage === "settings") settingsPage.forceActiveFocus();
            category = "fav";
            grid.currentIndex = 0;
            list.currentIndex = 0;
            if (Ui.launcherPage === "apps") search.forceActiveFocus();
            openAnim.restart();
        }
    }
    onResultsChanged: { grid.currentIndex = 0; list.currentIndex = 0; list.positionViewAtBeginning(); }

    // Clic fuera del menú = cerrar
    MouseArea {
        anchors.fill: parent
        onClicked: Ui.launcherOpen = false
    }

    // ── Panel ──
    Rectangle {
        id: panel
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.dockSize + Theme.dockMargin * 2
        width: 680
        height: Math.min(parent.height - Theme.barHeight - Theme.dockSize - 40, 620)
        radius: 16
        color: "#f50e0e0e"
        border.color: Theme.line
        clip: true

        ParallelAnimation {
            id: openAnim
            NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 150 }
            NumberAnimation { target: panel; property: "anchors.bottomMargin"
                              from: Theme.dockSize + Theme.dockMargin * 2 - 30
                              to: Theme.dockSize + Theme.dockMargin * 2
                              duration: 220; easing.type: Easing.OutCubic }
        }

        // Evitar que los clics dentro del panel lo cierren
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── Cabecera: usuario + buscador ──
            RowLayout {
                visible: Ui.launcherPage === "apps"
                Layout.fillWidth: true
                Layout.margins: 16
                spacing: 14

                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 20
                    color: Theme.nixDark
                    Text {
                        anchors.centerIn: parent
                        text: menu.fullName.charAt(0).toUpperCase()
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 18
                        font.bold: true
                    }
                }
                ColumnLayout {
                    spacing: 0
                    Layout.preferredWidth: 190
                    Layout.maximumWidth: 190
                    Text {
                        Layout.fillWidth: true
                        text: menu.fullName
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 3
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        text: menu.userName + "@" + (Quickshell.env("HOSTNAME") || "nixos")
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 260
                    Layout.preferredHeight: 40
                    radius: 10
                    color: Theme.surface
                    border.color: search.activeFocus ? Theme.nixDark : Theme.line

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10
                        Text {
                            text: "\u{F0349}"
                            color: Theme.nix
                            font.family: Theme.font
                            font.pixelSize: 18
                        }
                        TextInput {
                            id: search
                            Layout.fillWidth: true
                            color: Theme.fg
                            selectionColor: Theme.nixDark
                            font.family: Theme.font
                            font.pixelSize: 14
                            clip: true

                            Text {
                                visible: search.text === ""
                                text: Tr.t("Buscar…")
                                color: Theme.dim
                                font: search.font
                            }

                            Keys.onPressed: event => {
                                const v = menu.view;
                                switch (event.key) {
                                case Qt.Key_Escape:
                                    if (search.text !== "") search.text = "";
                                    else Ui.launcherOpen = false;
                                    break;
                                case Qt.Key_Return:
                                case Qt.Key_Enter: menu.launch(menu.results[v.currentIndex]); break;
                                case Qt.Key_Down:
                                    if (menu.gridMode) grid.moveCurrentIndexDown(); else list.incrementCurrentIndex();
                                    break;
                                case Qt.Key_Up:
                                    if (menu.gridMode) grid.moveCurrentIndexUp(); else list.decrementCurrentIndex();
                                    break;
                                case Qt.Key_Right:
                                    if (!menu.gridMode || search.cursorPosition < search.text.length) return;
                                    grid.moveCurrentIndexRight(); break;
                                case Qt.Key_Left:
                                    if (!menu.gridMode || search.cursorPosition > 0) return;
                                    grid.moveCurrentIndexLeft(); break;
                                case Qt.Key_Tab:
                                case Qt.Key_Backtab: {
                                    // Cambiar de categoría
                                    const i = menu.categories.findIndex(c => c.key === menu.category);
                                    const n = menu.categories.length;
                                    const d = event.key === Qt.Key_Tab ? 1 : -1;
                                    search.text = "";
                                    menu.category = menu.categories[(i + d + n) % n].key;
                                    break;
                                }
                                default: return;
                                }
                                event.accepted = true;
                            }
                        }
                    }
                }
            }

            // ── Cabecera de Ajustes: volver ──
            RowLayout {
                visible: Ui.launcherPage === "settings"
                Layout.fillWidth: true
                Layout.margins: 16
                Layout.preferredHeight: 40
                spacing: 12
                PowerButton {
                    icon: "\u{F004D}"; label: Tr.t("Volver")
                    onClicked: { Ui.launcherPage = "apps"; search.forceActiveFocus(); }
                }
                Text {
                    Layout.fillWidth: true
                    text: Tr.t("Ajustes")
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 6
                    font.bold: true
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.line }

            SettingsPage {
                id: settingsPage
                visible: Ui.launcherPage === "settings"
                Layout.fillWidth: true
                Layout.fillHeight: true
                focus: visible
                Keys.onEscapePressed: { Ui.launcherPage = "apps"; search.forceActiveFocus(); }
            }

            // ── Cuerpo: categorías + apps ──
            RowLayout {
                visible: Ui.launcherPage === "apps"
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Barra lateral de categorías
                ListView {
                    id: cats
                    Layout.preferredWidth: 180
                    Layout.fillHeight: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 8
                    clip: true
                    model: menu.categories
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: catItem
                        required property var modelData
                        readonly property bool selected: menu.query === "" && menu.category === modelData.key
                        width: cats.width - 16
                        x: 8
                        height: 36
                        radius: 8
                        color: selected ? Theme.surface : catMa.containsMouse ? "#121212" : "transparent"

                        Rectangle {
                            visible: catItem.selected
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3; height: 16; radius: 2
                            color: Theme.nix
                        }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            spacing: 10
                            Text {
                                text: catItem.modelData.icon
                                color: catItem.selected ? Theme.nix : Theme.dim
                                font.family: Theme.font
                                font.pixelSize: 16
                            }
                            Text {
                                Layout.fillWidth: true
                                text: catItem.modelData.name
                                color: catItem.selected ? Theme.fg : "#c8c8c8"
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize + 2
                            }
                        }
                        MouseArea {
                            id: catMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { search.text = ""; menu.category = catItem.modelData.key; search.forceActiveFocus(); }
                        }
                    }
                }

                Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Theme.line }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        id: sectionTitle
                        anchors { left: parent.left; top: parent.top; leftMargin: 18; topMargin: 14 }
                        text: menu.query !== "" ? Tr.t("Resultados")
                            : (menu.categoryDefs.find(c => c.key === menu.category) || {}).name || ""
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        font.bold: true
                    }

                    // Favoritos: cuadrícula de iconos
                    GridView {
                        id: grid
                        visible: menu.gridMode
                        anchors { fill: parent; topMargin: 40; leftMargin: 10; rightMargin: 10; bottomMargin: 8 }
                        clip: true
                        readonly property int cols: 4
                        cellWidth: Math.floor(width / cols)
                        cellHeight: 100
                        model: menu.gridMode ? menu.results : []
                        highlightMoveDuration: 0
                        boundsBehavior: Flickable.StopAtBounds
                        highlight: Rectangle { radius: 12; color: Theme.surface; border.color: Theme.nixDark }

                        delegate: Item {
                            id: gcell
                            required property var modelData
                            required property int index
                            width: grid.cellWidth
                            height: grid.cellHeight
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: grid.currentIndex = gcell.index
                                onClicked: menu.launch(gcell.modelData)
                            }
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6
                                IconImage {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitSize: 44
                                    source: Ui.iconFor(gcell.modelData, "")
                                }
                                Text {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    text: gcell.modelData.name
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize + 1
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    // Categorías y búsqueda: lista con nombre y descripción
                    ListView {
                        id: list
                        visible: !menu.gridMode
                        anchors { fill: parent; topMargin: 40; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
                        clip: true
                        model: menu.gridMode ? [] : menu.results
                        highlightMoveDuration: 0
                        highlightFollowsCurrentItem: true
                        boundsBehavior: Flickable.StopAtBounds
                        highlight: Rectangle { radius: 10; color: Theme.surface; border.color: Theme.nixDark }

                        delegate: Item {
                            id: lrow
                            required property var modelData
                            required property int index
                            width: list.width
                            height: 50
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: list.currentIndex = lrow.index
                                onClicked: menu.launch(lrow.modelData)
                            }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12
                                IconImage {
                                    implicitSize: 32
                                    source: Ui.iconFor(lrow.modelData, "")
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: lrow.modelData.name
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 2
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: lrow.modelData.genericName || lrow.modelData.comment || ""
                                        color: Theme.dim
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: menu.results.length === 0
                        text: menu.query !== "" ? Tr.t("Sin resultados") : Tr.t("Nada por aquí")
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: 14
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.line }

            // ── Pie: sesión y energía ──
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 10
                Layout.leftMargin: 14
                spacing: 4

                PowerButton { icon: "\u{F0493}"; label: Tr.t("Ajustes")
                              onClicked: { Ui.launcherPage = "settings"; settingsPage.forceActiveFocus(); } }
                Item { Layout.fillWidth: true }
                PowerButton { icon: "\u{F313}"; label: Tr.t("Salvapantallas")
                              onClicked: { Ui.launcherOpen = false; Quickshell.execDetached(["mono-screensaver"]); } }
                PowerButton { icon: "\u{F0343}"; label: Tr.t("Cerrar sesión"); onClicked: menu.power("logout") }
                PowerButton { icon: "\u{F04B2}"; label: Tr.t("Suspender"); onClicked: menu.power("suspend") }
                PowerButton { icon: "\u{F0709}"; label: Tr.t("Reiniciar"); onClicked: menu.power("reboot") }
                PowerButton { icon: "\u{F0425}"; label: Tr.t("Apagar"); danger: true; onClicked: menu.power("poweroff") }
            }
        }
    }
}
