import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick.Effects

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
        // qs ipc call launcher calculator → abre el lanzador en modo calculadora
        function calculator(): void {
            Ui.launcherPage = "apps";
            Ui.launcherOpen = true;
            menu.calcMode = true;
            search.text = "";
        }
    }

    // ── Datos ──
    readonly property string userName: Quickshell.env("USER") || ""
    property string fullName: userName
    // ── Dónde se abre ──
    // Junto al dock, en el hueco que dejan libre la barra y el dock:
    // encima si está abajo, debajo si está arriba, al lado si está a un lado y,
    // todo junto, en la esquina del botón de apps (como un menú de inicio).
    readonly property real freeW: width - Ui.reservedLeft - Ui.reservedRight
    readonly property real freeH: height - Ui.reservedTop - Ui.reservedBottom
    readonly property real panelX: Ui.merged ? 8
        : Ui.dockPos === "left" ? Ui.reservedLeft
        : Ui.dockPos === "right" ? width - Ui.reservedRight - panel.width
        : Ui.reservedLeft + (freeW - panel.width) / 2
    readonly property real panelY: Ui.merged ? (Ui.barPos === "bottom" ? height - Ui.reservedBottom - 8 - panel.height
                                                                   : Ui.reservedTop + 8)
        : Ui.dockPos === "top" ? Ui.reservedTop
        : Ui.dockPos === "bottom" ? height - Ui.reservedBottom - panel.height
        : Ui.reservedTop + (freeH - panel.height) / 2
    // Hacia dónde entra al abrirse (desde el lado del dock)
    readonly property point slideDir: Ui.dockPos === "left" ? Qt.point(-1, 0)
        : Ui.dockPos === "right" ? Qt.point(1, 0)
        : (Ui.dockPos === "top" || (Ui.merged && Ui.barPos === "top")) ? Qt.point(0, -1) : Qt.point(0, 1)
    readonly property string firstName: fullName.split(" ")[0]

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string greeting: {
        const h = clock.date.getHours();
        return h < 6 ? Tr.t("Buenas noches") : h < 13 ? Tr.t("Buenos días") : h < 21 ? Tr.t("Buenas tardes") : Tr.t("Buenas noches");
    }

    // Últimas apps abiertas desde aquí (sin las fijadas en favoritos)
    readonly property var recents: {
        DesktopEntries.applications.values;
        return (Settings.s.recent || []).filter(id => Ui.pinned.indexOf(id) < 0)
            .map(id => DesktopEntries.byId(id)).filter(e => e).slice(0, 6);
    }

    // Calculadora: "2+2*3", "15% de 80" no; solo números y + - * / ( ) ^ %
    readonly property string calc: {
        const q = search.text.trim().replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/");
        if (!/^[\d\s.+\-*\/()^%]+$/.test(q) || !/\d\s*[+\-*\/^%]\s*[\d(]/.test(q)) return "";
        try {
            const v = Function('"use strict"; return (' + q.replace(/\^/g, "**") + ")")();
            if (typeof v !== "number" || !isFinite(v)) return "";
            return String(Math.round(v * 1e10) / 1e10).replace(".", Tr.lang === "es" ? "," : ".");
        } catch (e) { return ""; }
    }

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
        { key: "shared", name: Tr.t("De otros usuarios"), icon: "\u{F0849}", cats: [] },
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
        d.key === "fav" || d.key === "all" || (d.key === "shared" ? Shared.apps.length > 0 : (byCategory[d.key] || []).length > 0))

    property string category: "fav"
    readonly property string query: search.text.trim().toLowerCase()
    readonly property bool gridMode: query === "" && category === "fav"

    readonly property var results: {
        if (query !== "") {
            const scored = [];
            for (const e of allApps.concat(Shared.apps)) {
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
        if (category === "shared") return Shared.apps;
        return byCategory[category] || [];
    }

    readonly property var view: gridMode ? grid : list

    // Menú de clic derecho sobre una app: abrir, fijar en el dock, abrir al iniciar
    function openCtx(e, item, mx, my) {
        if (!e || e.shared) return;
        const p = item.mapToItem(null, mx, my);
        ctx.entry = e;
        ctx.x = Math.min(p.x, menu.width - ctx.width - 8);
        ctx.y = Math.min(p.y, menu.height - ctx.implicitHeight - 8);
    }

    function launch(e) {
        if (!e) return;
        // De otro usuario: primero su contraseña (cuadro de abajo)
        if (e.shared) { Shared.error = ""; sharedAsk.app = e; return; }
        Ui.launcherOpen = false;
        Settings.addRecent(e.id);
        e.execute();
    }

    // Modo calculadora (botón del pie): teclado en pantalla en vez de las apps
    property bool calcMode: false
    function calcKey(k) {
        if (k === "C") search.text = "";
        else if (k === "⌫") search.text = search.text.slice(0, -1);
        else if (k === "=") { if (calc !== "") search.text = calc; }
        else search.text += (k === "−" ? "-" : k);
        search.forceActiveFocus();
    }

    function copyCalc() {
        Quickshell.execDetached(["wl-copy", calc]);
        Ui.launcherOpen = false;
    }

    function power(cmd) {
        Ui.launcherOpen = false;
        if (cmd === "logout") Niri.action("quit", "--skip-confirmation");
        // swayidle (mono-idle) atiende lock-session y lanza swaylock
        else if (cmd === "lock") Quickshell.execDetached(["loginctl", "lock-session"]);
        else Quickshell.execDetached(["systemctl", cmd]);
    }

    onVisibleChanged: {
        if (!visible) ctx.entry = null;
        if (visible) {
            search.text = "";
            calcMode = false;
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

    // Sombra suave debajo del panel
    RectangularShadow {
        anchors.fill: panel
        opacity: panel.opacity
        radius: panel.radius
        blur: 48
        spread: 2
        offset.y: 12
        color: "#c0000000"
    }

    // ── Panel ──
    Rectangle {
        id: panel
        x: menu.panelX
        y: menu.panelY
        property real slide: 0
        transform: Translate { x: menu.slideDir.x * panel.slide; y: menu.slideDir.y * panel.slide }
        width: Math.min(menu.freeW - 40, 720)
        height: Math.min(menu.freeH - 40, 640)
        radius: 20
        border.color: "#1fffffff"
        clip: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#f7141619" }
            GradientStop { position: 0.35; color: "#f70e0e0f" }
            GradientStop { position: 1.0; color: "#f70b0b0b" }
        }

        // Brillo azul Nix en el borde superior
        Rectangle {
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 1 }
            width: parent.width * 0.6
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.accentGlow }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ParallelAnimation {
            id: openAnim
            NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 150 }
            NumberAnimation { target: panel; property: "slide"; from: 30; to: 0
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

                // Avatar: inicial con anillo azul
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    radius: 22
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.nix }
                        GradientStop { position: 1.0; color: Theme.nixDark }
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: width / 2
                        color: "#161a20"
                        Text {
                            anchors.centerIn: parent
                            text: menu.fullName.charAt(0).toUpperCase()
                            color: Theme.nix
                            font.family: Theme.font
                            font.pixelSize: 18
                            font.bold: true
                        }
                    }
                }
                ColumnLayout {
                    spacing: 1
                    Layout.preferredWidth: 200
                    Layout.maximumWidth: 200
                    Text {
                        Layout.fillWidth: true
                        text: menu.greeting + ", " + menu.firstName
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 3
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Qt.locale(Tr.lang === "es" ? "es_ES" : "en_US").toString(clock.date, Tr.lang === "es" ? "dddd d 'de' MMMM" : "dddd, MMMM d")
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 260
                    Layout.preferredHeight: 42
                    radius: 21
                    color: search.activeFocus ? "#1a1d22" : Theme.surface
                    border.color: search.activeFocus ? Theme.nixDark : Theme.line
                    Behavior on color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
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
                                    if (menu.calcMode) { menu.calcMode = false; search.text = ""; break; }
                                    if (search.text !== "") search.text = "";
                                    else Ui.launcherOpen = false;
                                    break;
                                case Qt.Key_Return:
                                case Qt.Key_Enter:
                                    if (menu.calcMode) menu.calcKey("=");
                                    else if (menu.calc !== "" && menu.results.length === 0) menu.copyCalc();
                                    else menu.launch(menu.results[v.currentIndex]);
                                    break;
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
                                    menu.calcMode = false;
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
                        readonly property bool selected: !menu.calcMode && menu.query === "" && menu.category === modelData.key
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
                            onClicked: { search.text = ""; menu.calcMode = false; menu.category = catItem.modelData.key; search.forceActiveFocus(); }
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
                        text: menu.calcMode || (menu.calc !== "" && menu.results.length === 0) ? Tr.t("Calculadora")
                            : menu.query !== "" ? Tr.t("Resultados")
                            : (menu.categoryDefs.find(c => c.key === menu.category) || {}).name || ""
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        font.bold: true
                    }

                    // Favoritos: cuadrícula de iconos
                    GridView {
                        id: grid
                        visible: menu.gridMode && !menu.calcMode
                        anchors { fill: parent; topMargin: 40; leftMargin: 10; rightMargin: 10
                                  bottomMargin: recentStrip.visible ? recentStrip.height + 16 : 8 }
                        clip: true
                        readonly property int cols: 4
                        cellWidth: Math.floor(width / cols)
                        cellHeight: 100
                        model: menu.gridMode ? menu.results : []
                        highlightMoveDuration: 0
                        boundsBehavior: Flickable.StopAtBounds
                        highlight: Rectangle { radius: 14; color: Theme.accentSoft; border.color: Theme.accentLine }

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
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: mouse => mouse.button === Qt.RightButton
                                    ? menu.openCtx(gcell.modelData, gcell, mouse.x, mouse.y) : menu.launch(gcell.modelData)
                            }
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6
                                IconImage {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitSize: 44
                                    source: Ui.iconFor(gcell.modelData, "")
                                    scale: grid.currentIndex === gcell.index ? 1.1 : 1
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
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
                        visible: !menu.gridMode && !menu.calcMode
                        anchors { fill: parent; topMargin: 40; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
                        clip: true
                        model: menu.gridMode ? [] : menu.results
                        highlightMoveDuration: 0
                        highlightFollowsCurrentItem: true
                        boundsBehavior: Flickable.StopAtBounds
                        highlight: Rectangle { radius: 12; color: Theme.accentSoft; border.color: Theme.accentLine }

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
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: mouse => mouse.button === Qt.RightButton
                                    ? menu.openCtx(lrow.modelData, lrow, mouse.x, mouse.y) : menu.launch(lrow.modelData)
                            }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12
                                IconImage {
                                    implicitSize: 32
                                    source: Ui.iconFor(lrow.modelData, "")
                                    Text {
                                        visible: lrow.modelData.shared === true
                                        anchors { right: parent.right; bottom: parent.bottom; margins: -3 }
                                        text: "\u{F033E}"
                                        color: Theme.nix
                                        font.family: Theme.font
                                        font.pixelSize: 13
                                    }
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

                    // Contraseña del dueño para abrir un programa de otro usuario
                    Rectangle {
                        id: sharedAsk
                        property var app: null
                        visible: app !== null
                        z: 10
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
                        height: askCol.implicitHeight + 24
                        radius: 12
                        color: Theme.surface
                        border.color: Theme.nixDark
                        onVisibleChanged: { askInput.text = ""; if (visible) askInput.forceActiveFocus(); else search.forceActiveFocus(); }
                        Connections {
                            target: Shared
                            function onLaunched() { sharedAsk.app = null; Ui.launcherOpen = false; }
                            function onErrorChanged() { if (Shared.error !== "") { askInput.text = ""; askInput.forceActiveFocus(); } }
                        }
                        Connections { target: Ui; function onLauncherOpenChanged() { sharedAsk.app = null; if (Ui.launcherOpen) Shared.refresh(); } }
                        ColumnLayout {
                            id: askCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                            spacing: 8
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: sharedAsk.app ? Tr.t("«%1» es de %2. Escribe su contraseña para abrirlo con su cuenta.")
                                                        .arg(sharedAsk.app.name).arg(sharedAsk.app.ownerName) : ""
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize + 1
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: 8
                                color: Theme.bg
                                border.color: askInput.activeFocus ? Theme.nix : Theme.line
                                TextInput {
                                    id: askInput
                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize + 2
                                    echoMode: TextInput.Password
                                    enabled: !Shared.busy
                                    Keys.onReturnPressed: if (text !== "" && sharedAsk.app) Shared.run(sharedAsk.app, text)
                                    Keys.onEnterPressed: if (text !== "" && sharedAsk.app) Shared.run(sharedAsk.app, text)
                                    Keys.onEscapePressed: sharedAsk.app = null
                                    Text {
                                        visible: parent.text === ""
                                        text: Shared.busy ? Tr.t("Comprobando…")
                                            : sharedAsk.app ? Tr.t("Contraseña de %1 (Intro para abrir, Esc para cancelar)").arg(sharedAsk.app.owner) : ""
                                        color: Theme.faint
                                        font: parent.font
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }
                            Text {
                                visible: Shared.error !== ""
                                Layout.fillWidth: true
                                text: Shared.error.charAt(0).toUpperCase() + Shared.error.slice(1)
                                color: Theme.red
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                            }
                        }
                    }

                    // Recientes (debajo de favoritos)
                    Item {
                        id: recentStrip
                        visible: menu.gridMode && !menu.calcMode && menu.recents.length > 0
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                        height: 92
                        Text {
                            id: recentTitle
                            x: 8
                            text: Tr.t("Recientes")
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 1
                            font.bold: true
                        }
                        Row {
                            anchors { top: recentTitle.bottom; topMargin: 8; left: parent.left; right: parent.right }
                            spacing: 6
                            Repeater {
                                model: menu.recents
                                delegate: Rectangle {
                                    id: rc
                                    required property var modelData
                                    width: 64; height: 64; radius: 14
                                    color: rcMa.containsMouse ? Theme.accentSoft : Theme.surface
                                    border.color: rcMa.containsMouse ? Theme.accentLine : Theme.line
                                    IconImage {
                                        anchors.centerIn: parent
                                        implicitSize: 34
                                        source: Ui.iconFor(rc.modelData, "")
                                        scale: rcMa.containsMouse ? 1.1 : 1
                                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                                    }
                                    MouseArea {
                                        id: rcMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        onClicked: mouse => mouse.button === Qt.RightButton
                                            ? menu.openCtx(rc.modelData, rc, mouse.x, mouse.y) : menu.launch(rc.modelData)
                                    }
                                    // Nombre al pasar el ratón
                                    Rectangle {
                                        visible: rcMa.containsMouse
                                        anchors { bottom: parent.top; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
                                        width: tipText.implicitWidth + 16; height: 24; radius: 6
                                        color: Theme.bg
                                        border.color: Theme.line
                                        z: 10
                                        Text {
                                            id: tipText
                                            anchors.centerIn: parent
                                            text: rc.modelData.name
                                            color: Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── Calculadora (botón del pie) ──
                    ColumnLayout {
                        visible: menu.calcMode
                        anchors { fill: parent; topMargin: 40; leftMargin: 18; rightMargin: 18; bottomMargin: 14 }
                        spacing: 10

                        // Pantalla: lo escrito y el resultado
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 92
                            radius: 14
                            color: Theme.accentSoft
                            border.color: Theme.accentLine
                            ColumnLayout {
                                anchors { fill: parent; leftMargin: 16; rightMargin: 16; topMargin: 10; bottomMargin: 10 }
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                    text: search.text === "" ? "0" : search.text
                                    color: Theme.dim
                                    font.family: Theme.font
                                    font.pixelSize: 16
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        visible: menu.calc !== ""
                                        text: Tr.t("Copiar")
                                        color: copyMa.containsMouse ? Theme.fg : Theme.nix
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 1
                                        MouseArea { id: copyMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menu.copyCalc() }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideLeft
                                        text: menu.calc !== "" ? "= " + menu.calc : ""
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 28
                                        font.bold: true
                                    }
                                }
                            }
                        }

                        // Teclado
                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 4
                            rowSpacing: 8
                            columnSpacing: 8
                            Repeater {
                                model: ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "0", ",", "⌫", "="]
                                delegate: Rectangle {
                                    id: key
                                    required property string modelData
                                    readonly property bool op: "÷×−+()".indexOf(modelData) >= 0
                                    readonly property bool eq: modelData === "="
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    color: keyMa.pressed ? Theme.nixDark
                                         : eq ? (keyMa.containsMouse ? "#6b8fd6" : Theme.nixDark)
                                         : keyMa.containsMouse ? "#24282e" : Theme.surface
                                    border.color: eq ? Theme.nix : Theme.line
                                    Behavior on color { ColorAnimation { duration: 90 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: key.modelData
                                        color: key.eq ? Theme.fg : key.op ? Theme.nix : key.modelData === "C" ? Theme.red : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 20
                                        font.bold: key.op || key.eq
                                    }
                                    MouseArea {
                                        id: keyMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: menu.calcKey(key.modelData)
                                    }
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: Tr.t("También con el teclado · Intro = resultado · Esc = salir")
                            color: Theme.faint
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }
                    }

                    // Calculadora: resultado de lo escrito (Intro = copiar)
                    Rectangle {
                        visible: !menu.calcMode && menu.calc !== "" && menu.results.length === 0
                        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 44; leftMargin: 16; rightMargin: 16 }
                        height: 84
                        radius: 14
                        color: Theme.accentSoft
                        border.color: Theme.accentLine
                        RowLayout {
                            anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                            spacing: 14
                            Text { text: "\u{F00EC}"; color: Theme.nix; font.family: Theme.font; font.pixelSize: 26 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: "= " + menu.calc
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 24
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: Tr.t("Intro para copiar el resultado")
                                    color: Theme.dim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                }
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: menu.copyCalc() }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !menu.calcMode && menu.results.length === 0 && menu.calc === ""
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
                PowerButton { icon: "\u{F00EC}"; label: Tr.t("Calculadora")
                              onClicked: {
                                  Ui.launcherPage = "apps";
                                  menu.calcMode = !menu.calcMode;
                                  search.text = "";
                                  search.forceActiveFocus();
                              } }
                Item { Layout.fillWidth: true }
                PowerButton { icon: "\u{F313}"; label: Tr.t("Salvapantallas")
                              onClicked: { Ui.launcherOpen = false; Quickshell.execDetached(["mono-screensaver"]); } }
                PowerButton { icon: "\u{F033E}"; label: Tr.t("Bloquear"); onClicked: menu.power("lock") }
                PowerButton { icon: "\u{F0343}"; label: Tr.t("Cerrar sesión"); confirm: true; onClicked: menu.power("logout") }
                PowerButton { icon: "\u{F04B2}"; label: Tr.t("Suspender"); onClicked: menu.power("suspend") }
                PowerButton { icon: "\u{F0709}"; label: Tr.t("Reiniciar"); confirm: true; onClicked: menu.power("reboot") }
                PowerButton { icon: "\u{F0425}"; label: Tr.t("Apagar"); danger: true; confirm: true; onClicked: menu.power("poweroff") }
            }
        }
    }

            component CtxItem: Rectangle {
                id: ci
                property string icon
                property string text
                signal clicked()
                Layout.fillWidth: true
                implicitHeight: 32
                radius: 8
                color: ciMa.containsMouse ? Theme.surface : "transparent"
                RowLayout {
                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                    spacing: 10
                    Text { text: ci.icon; color: Theme.nix; font.family: Theme.font; font.pixelSize: Theme.fontSize + 5 }
                    Text { text: ci.text; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + 2; Layout.fillWidth: true; elide: Text.ElideRight }
                }
                MouseArea { id: ciMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ci.clicked(); ctx.entry = null; } }
            }

    // ── Menú contextual de una app ──
    Item {
        anchors.fill: parent
        visible: ctx.entry !== null
        z: 100
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: ctx.entry = null
        }
        Rectangle {
            id: ctx
            property var entry: null
            readonly property string eid: entry ? entry.id : ""
            width: 250
            implicitHeight: ctxCol.implicitHeight + 12
            height: implicitHeight
            radius: 12
            color: Theme.bg
            border.color: Theme.line
            ColumnLayout {
                id: ctxCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                spacing: 1
                Text {
                    Layout.fillWidth: true; Layout.margins: 6
                    text: ctx.entry ? ctx.entry.name : ""
                    color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize + 1; elide: Text.ElideRight
                }
                CtxItem { icon: "\u{F040A}"; text: Tr.t("Abrir"); onClicked: { const e = ctx.entry; menu.launch(e); } }
                CtxItem {
                    icon: Settings.isPinned(ctx.eid) ? "\u{F0404}" : "\u{F0403}"
                    text: Settings.isPinned(ctx.eid) ? Tr.t("Quitar del dock") : Tr.t("Fijar en el dock")
                    onClicked: Settings.togglePin(ctx.eid)
                }
                CtxItem {
                    icon: "\u{F0342}"
                    text: Settings.isAutostart(ctx.eid) ? Tr.t("No abrir al iniciar sesión") : Tr.t("Abrir al iniciar sesión")
                    onClicked: Settings.toggleAutostart(ctx.eid)
                }
            }
        }
    }
}
