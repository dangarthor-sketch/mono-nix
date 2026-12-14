import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Dock inferior Mono Nix (uno por pantalla): apps fijadas + abiertas
PanelWindow {
    id: dock
    required property var modelData
    screen: modelData

    // La ventana mide justo lo que la pastilla (centrada abajo)
    anchors { bottom: true }
    margins { bottom: Theme.dockMargin }
    implicitWidth: pill.width
    implicitHeight: Theme.dockSize
    // Autoocultable: no reserva espacio, las ventanas usan toda la pantalla
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell-dock"
    WlrLayershell.layer: WlrLayer.Top
    // Oculto = sin ventana
    visible: shown


    // ── Autoocultar ──
    // Visible si el ratón está encima, si el escritorio actual está vacío
    // o si el lanzador está abierto. Se esconde 0,6 s después de salir.
    readonly property bool workspaceEmpty: {
        Niri.rev;
        const ws = Niri.workspaces.find(w => w.is_active && dock.screen && w.output === dock.screen.name);
        return ws ? !Niri.hasWindows(ws.id) : false;
    }
    readonly property bool wantShown: pillHover.hovered || triggerHover.hovered
                                      || workspaceEmpty || Ui.launcherOpen
    property bool shown: true
    onWantShownChanged: {
        if (wantShown) { hideTimer.stop(); shown = true; }
        else hideTimer.restart();
    }
    Component.onCompleted: if (!wantShown) hideTimer.restart()
    onShownChanged: {
        if (!shown) tip.target = null;
        else sampler.requestPaint();
    }

    // ── Contorno ──
    // Línea redonda alrededor del dock, del color opuesto al fondo de pantalla
    // que tiene detrás: oscura si ahí el fondo es claro, clara si es oscuro.
    // El brillo se mide leyendo la imagen del fondo (o la miniatura, si es un
    // vídeo) en la franja de abajo en el centro.
    property real behindLuma: 0
    readonly property color outline: behindLuma > 0.5 ? "#d9000000" : "#d9ffffff"

    Timer {
        id: hideTimer
        interval: 600
        onTriggered: if (!dock.wantShown) dock.shown = false
    }

    // Franja invisible en el borde inferior para hacer aparecer el dock
    // (ventana aparte y sin cristal)
    PanelWindow {
        screen: dock.screen
        anchors { bottom: true }
        implicitWidth: Math.max(pill.width, 300)
        implicitHeight: 2
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.layer: WlrLayer.Top
        HoverHandler { id: triggerHover }
    }

    // Lista de elementos: fijadas primero (abiertas o no), después el resto de abiertas
    readonly property var items: {
        Niri.rev;
        DesktopEntries.applications.values;
        const byKey = {};
        const out = [];
        for (const id of Ui.pinned) {
            const e = DesktopEntries.byId(id);
            if (!e) continue;
            const it = { key: e.id, entry: e, appId: id, pinned: true, windows: [] };
            byKey[e.id] = it;
            out.push(it);
        }
        const wins = Object.values(Niri.windows).sort((a, b) => a.id - b.id);
        for (const w of wins) {
            const e = Ui.entryFor(w.app_id);
            const key = e ? e.id : (w.app_id || "?");
            let it = byKey[key];
            if (!it) {
                it = { key: key, entry: e, appId: w.app_id, pinned: false, windows: [] };
                byKey[key] = it;
                out.push(it);
            }
            it.windows.push(w);
        }
        return out;
    }

    function activate(it) {
        if (it.windows.length === 0) {
            if (it.entry) it.entry.execute();
            return;
        }
        // Si ya tiene el foco, pasar a la siguiente ventana de la misma app
        const f = Niri.focusedWindow;
        let i = f ? it.windows.findIndex(w => w.id === f.id) : -1;
        const next = it.windows[(i + 1) % it.windows.length];
        Niri.action("focus-window", "--id", String(next.id));
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: row.implicitWidth + 16
        height: Theme.dockSize
        radius: 16
        // Burbuja invisible: solo se ven los iconos y el contorno
        color: "transparent"
        border.width: 1.5
        border.color: dock.outline
        Behavior on border.color { ColorAnimation { duration: 300 } }

        // Lee el fondo reducido a 64×36 y mide la franja de detrás del dock
        Canvas {
            id: sampler
            width: 64; height: 36
            opacity: 0
            enabled: false
            renderStrategy: Canvas.Immediate
            readonly property string src: {
                const c = Wallpapers.current;
                if (!Wallpapers.isVideo(c)) return c;
                const w = Wallpapers.all.find(x => x.path === c);
                return w && w.thumb ? w.thumb : "";
            }
            readonly property string url: src !== "" ? "file://" + src : ""
            onUrlChanged: if (url !== "") loadImage(url)
            Component.onCompleted: { Wallpapers.refresh(); if (url !== "") loadImage(url); }
            onImageLoaded: requestPaint()
            onPaint: {
                if (url === "" || !isImageLoaded(url)) return;
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.drawImage(url, 0, 0, width, height);
                const d = ctx.getImageData(22, 31, 20, 5).data;
                let sum = 0;
                for (let i = 0; i < d.length; i += 4)
                    sum += 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
                dock.behindLuma = sum / (d.length / 4) / 255;
            }
        }

        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        HoverHandler { id: pillHover }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 4

            // Botón del lanzador
            DockButton {
                hint: Tr.t("Aplicaciones")
                onClicked: Ui.launcherOpen = !Ui.launcherOpen
                Text {
                    anchors.centerIn: parent
                    text: "󰀻"
                    color: Ui.launcherOpen && Ui.launcherPage === "apps" ? Theme.nix : Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 26
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: Theme.dockSize - 22
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                color: Theme.line
            }

            Repeater {
                model: dock.items
                delegate: DockButton {
                    id: btn
                    required property var modelData
                    required property int index
                    readonly property bool running: modelData.windows.length > 0
                    readonly property bool focused: Niri.focusedWindow
                        && modelData.windows.some(w => w.id === Niri.focusedWindow.id)
                    hint: modelData.entry ? modelData.entry.name : modelData.appId
                    onClicked: dock.activate(modelData)
                    onMiddleClicked: if (modelData.entry) modelData.entry.execute()

                    // Separador entre fijadas y el resto
                    Rectangle {
                        visible: !btn.modelData.pinned && btn.index > 0 && dock.items[btn.index - 1].pinned
                        x: -4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: Theme.dockSize - 22
                        color: Theme.line
                    }

                    IconImage {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        implicitSize: btn.hovered ? 38 : 34
                        source: Ui.iconFor(btn.modelData.entry, btn.modelData.appId)
                        Behavior on implicitSize { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    // Indicador de app abierta (más ancho si tiene el foco)
                    Rectangle {
                        visible: btn.running
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        width: btn.focused ? 16 : 5
                        height: 4
                        radius: 2
                        color: btn.focused ? Theme.nix : Theme.dim
                        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: Theme.dockSize - 22
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                color: Theme.line
            }

            // Ajustes (abre el lanzador en la página de ajustes)
            DockButton {
                hint: Tr.t("Ajustes")
                onClicked: {
                    if (Ui.launcherOpen && Ui.launcherPage === "settings") Ui.launcherOpen = false;
                    else Ui.openSettings();
                }
                Text {
                    anchors.centerIn: parent
                    text: "\u{F0493}"
                    color: Ui.launcherOpen && Ui.launcherPage === "settings" ? Theme.nix : Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 24
                }
            }
        }
    }

    // Nombre de la app bajo el ratón, encima del dock
    PopupWindow {
        id: tip
        property string text: ""
        property Item target: null
        visible: target !== null && text !== ""
        anchor.item: target
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        anchor.margins.top: -8
        implicitWidth: tipLabel.implicitWidth + 20
        implicitHeight: tipLabel.implicitHeight + 10
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            radius: 8
            color: Theme.surface
            border.color: Theme.line
            Text {
                id: tipLabel
                anchors.centerIn: parent
                text: tip.text
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 2
            }
        }
    }

    component DockButton: Item {
        id: b
        property string hint: ""
        readonly property bool hovered: ma.containsMouse
        signal clicked()
        signal middleClicked()
        Layout.preferredWidth: Theme.dockSize - 8
        Layout.preferredHeight: Theme.dockSize - 8

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: b.hovered ? Theme.surface : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: mouse => mouse.button === Qt.MiddleButton ? b.middleClicked() : b.clicked()
            onContainsMouseChanged: {
                if (containsMouse) { tip.text = b.hint; tip.target = b; }
                else if (tip.target === b) tip.target = null;
            }
        }
    }
}
