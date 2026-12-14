import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Dock Mono Nix (uno por pantalla): apps fijadas + abiertas.
// Va abajo, a la izquierda, a la derecha, arriba o dentro de la barra
// ("todo junto"), según Ajustes → Barra y reloj (Ui.dockPos).
PanelWindow {
    id: dock
    required property var modelData
    screen: modelData

    readonly property bool merged: Ui.merged
    readonly property bool vertical: Ui.dockVertical
    // Borde de la pantalla en el que está
    readonly property string edge: merged ? Ui.barPos : Ui.dockPos
    // Grosor del dock: el de la barra si va dentro de ella
    readonly property int size: merged ? Ui.barSize : Theme.dockSize
    // Separación del borde (si comparte borde con la barra, va por encima de ella)
    // Mantener siempre visible (Ajustes → Barra y reloj): reserva su sitio y las
    // ventanas no se le ponen debajo. Todo junto no cuenta: va con la barra.
    readonly property bool keep: !merged && !Settings.s.dockAutoHide
    // Si reserva sitio, niri ya lo coloca después de la barra; si no, se aparta él
    readonly property int gap: merged ? 0 : Theme.dockMargin + (!keep && edge === Ui.barPos ? Ui.barSize : 0)

    // ── Que quepa siempre ──
    // Espacio a lo largo del dock: el ancho (o alto) de la pantalla menos la barra
    // o, todo junto, el hueco entre los dos lados de la barra. Si con todas las
    // apps abiertas no cabe, los botones se encogen para no pisar nada.
    readonly property real room: {
        if (!screen) return 1000;
        if (merged) return Ui.barRightStart - Ui.barLeftEnd - 24;
        if (vertical) return screen.height - (Ui.barPos === "top" ? Ui.barSize : 0)
                             - (Ui.barPos === "bottom" ? Ui.barSize : 0) - 2 * Theme.dockMargin;
        return screen.width - 2 * Theme.dockMargin;
    }
    // 2 botones fijos (lanzador y ajustes), las apps y ~3 separadores de 9 px
    readonly property int btn: Math.max(20, Math.min(size - 8,
        Math.floor((room - 16 - 30) / (items.length + 2)) - 4))

    // La ventana mide justo lo que la pastilla, centrada en su borde.
    // Todo junto: encima de la barra, justo después de su parte izquierda.
    anchors {
        bottom: edge === "bottom"; top: edge === "top"
        left: edge === "left" || merged; right: edge === "right"
    }
    margins {
        bottom: edge === "bottom" ? gap : 0
        top: edge === "top" ? gap : 0
        left: merged ? Ui.barLeftEnd + 12 : edge === "left" ? gap : 0
        right: edge === "right" ? gap : 0
    }
    implicitWidth: vertical ? size : pill.width
    implicitHeight: vertical ? pill.height : size
    // Autoocultable: no reserva espacio, las ventanas usan toda la pantalla.
    // Si se mantiene siempre, reserva su sitio (tamaño + margen).
    exclusionMode: keep ? ExclusionMode.Auto : ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell-dock"
    // Todo junto: capa superior (encima de la barra). Esa capa no se mueve con
    // el escritorio al cambiar de uno a otro, así que las apps se quedan quietas.
    WlrLayershell.layer: merged ? WlrLayer.Overlay : WlrLayer.Top
    // Oculto = sin ventana (cuando acaba la animación de salida)
    visible: shown || reveal > 0.01

    // ── Animación de aparecer y desaparecer ──
    // 0 = oculto, 1 = visible. El dock entra desde su borde mientras se hace
    // visible y crece un poco; al ocultarse hace lo mismo al revés.
    property real reveal: shown ? 1 : 0
    // Todo junto no se anima: se queda quieto con la barra
    Behavior on reveal { enabled: !dock.merged; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }


    // ── Autoocultar ──
    // Visible si el ratón está encima, si el escritorio actual está vacío
    // o si el lanzador está abierto. Se esconde 0,6 s después de salir.
    // Se ve siempre si se ha elegido mantenerlo, y dentro de la barra ("todo
    // junto") también, salvo con una ventana en pantalla completa de verdad
    // (vídeo, F11), que tapa la barra.
    readonly property bool workspaceEmpty: {
        Niri.rev;
        const ws = Niri.workspaces.find(w => w.is_active && dock.screen && w.output === dock.screen.name);
        return ws ? !Niri.hasWindows(ws.id) : false;
    }
    readonly property bool wantShown: pillHover.hovered || triggerHover.hovered
                                      || workspaceEmpty || Ui.launcherOpen || keep
                                      || (merged && !Niri.isFullscreen(dock.screen))
    property bool shown: true
    // Al salir el ratón espera 0,6 s; al cambiar de escritorio (o abrir una
    // ventana) se va casi enseguida, a la par que la animación de niri
    readonly property bool hovering: pillHover.hovered || triggerHover.hovered
    property double hoverEndedAt: 0
    onHoveringChanged: if (!hovering) hoverEndedAt = Date.now()
    onWantShownChanged: {
        if (wantShown) { hideTimer.stop(); shown = true; }
        else {
            hideTimer.interval = Date.now() - hoverEndedAt < 100 ? 600 : 150;
            hideTimer.restart();
        }
    }
    Component.onCompleted: if (!wantShown) hideTimer.restart()
    onShownChanged: {
        if (!shown) tip.target = null;
        else sampler.requestPaint();
    }
    onEdgeChanged: sampler.requestPaint()

    // ── Contorno ──
    // Línea redonda alrededor del dock, del color opuesto al fondo de pantalla
    // que tiene detrás: oscura si ahí el fondo es claro, clara si es oscuro.
    // El brillo se mide leyendo la imagen del fondo (o la miniatura, si es un
    // vídeo) en la franja del borde donde está el dock.
    property real behindLuma: 0
    readonly property color outline: behindLuma > 0.5 ? "#d9000000" : "#d9ffffff"

    Timer {
        id: hideTimer
        interval: 600
        onTriggered: if (!dock.wantShown) dock.shown = false
    }

    // Franja invisible en su borde para hacer aparecer el dock
    // (ventana aparte; dentro de la barra no hace falta)
    PanelWindow {
        screen: dock.screen
        visible: !dock.merged && !dock.keep
        anchors { bottom: dock.edge === "bottom"; top: dock.edge === "top"; left: dock.edge === "left"; right: dock.edge === "right" }
        implicitWidth: dock.vertical ? 2 : Math.max(pill.width, 300)
        implicitHeight: dock.vertical ? Math.max(pill.height, 300) : 2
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
        // Centrado en su borde; todo junto: justo después de la parte izquierda
        // de la barra, como en un escritorio estándar
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        // Animación: transparencia, tamaño y un desplazamiento hacia su borde
        opacity: dock.reveal
        scale: 0.92 + 0.08 * dock.reveal
        transform: Translate {
            readonly property real off: (1 - dock.reveal) * 14
            x: dock.edge === "left" ? -off : dock.edge === "right" ? off : 0
            y: dock.edge === "top" ? -off : dock.edge === "bottom" ? off : 0
        }
        width: dock.vertical ? dock.size : row.implicitWidth + 16
        height: dock.vertical ? row.implicitHeight + 16 : dock.size
        radius: 16
        // Burbuja invisible: solo se ven los iconos y el contorno
        // (dentro de la barra, sin contorno)
        color: "transparent"
        border.width: dock.merged ? 0 : 1.5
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
                // franja del borde donde está el dock
                const e = dock.edge;
                const d = (e === "top" ? ctx.getImageData(22, 0, 20, 5)
                         : e === "left" ? ctx.getImageData(0, 8, 5, 20)
                         : e === "right" ? ctx.getImageData(59, 8, 5, 20)
                         : ctx.getImageData(22, 31, 20, 5)).data;
                let sum = 0;
                for (let i = 0; i < d.length; i += 4)
                    sum += 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
                dock.behindLuma = sum / (d.length / 4) / 255;
            }
        }

        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        HoverHandler { id: pillHover }

        // En fila (abajo, arriba, en la barra) o en columna (izquierda, derecha)
        GridLayout {
            id: row
            anchors.centerIn: parent
            columns: dock.vertical ? 1 : 100
            rowSpacing: 4
            columnSpacing: 4

            // Botón del lanzador
            DockButton {
                hint: Tr.t("Aplicaciones")
                onClicked: Ui.launcherOpen = !Ui.launcherOpen
                Text {
                    anchors.centerIn: parent
                    text: "󰀻"
                    color: Ui.launcherOpen && Ui.launcherPage === "apps" ? Theme.nix : Theme.fg
                    font.family: Theme.font
                    font.pixelSize: dock.merged ? 20 : 26
                }
            }

            Rectangle {
                Layout.preferredWidth: dock.vertical ? dock.size - 22 : 1
                Layout.preferredHeight: dock.vertical ? 1 : dock.size - 22
                Layout.alignment: Qt.AlignCenter
                Layout.leftMargin: dock.vertical ? 0 : 4
                Layout.rightMargin: dock.vertical ? 0 : 4
                Layout.topMargin: dock.vertical ? 4 : 0
                Layout.bottomMargin: dock.vertical ? 4 : 0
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
                        x: dock.vertical ? (parent.width - width) / 2 : -4
                        y: dock.vertical ? -4 : (parent.height - height) / 2
                        width: dock.vertical ? dock.size - 22 : 1
                        height: dock.vertical ? 1 : dock.size - 22
                        color: Theme.line
                    }

                    IconImage {
                        anchors.centerIn: parent
                        // un poco apartado del indicador de app abierta
                        anchors.verticalCenterOffset: dock.edge === "bottom" ? -2 : dock.edge === "top" ? 2 : 0
                        anchors.horizontalCenterOffset: dock.edge === "left" ? 2 : dock.edge === "right" ? -2 : 0
                        implicitSize: Math.min(dock.btn - 6, dock.merged ? (btn.hovered ? 30 : 27) : (btn.hovered ? 38 : 34))
                        source: Ui.iconFor(btn.modelData.entry, btn.modelData.appId)
                        Behavior on implicitSize { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    // Indicador de app abierta (más largo si tiene el foco), en el
                    // lado que da al borde de la pantalla
                    Rectangle {
                        visible: btn.running
                        readonly property int len: btn.focused ? 16 : 5
                        width: dock.vertical ? 4 : len
                        height: dock.vertical ? len : 4
                        x: dock.edge === "left" ? 2 : dock.edge === "right" ? parent.width - 6 : (parent.width - width) / 2
                        y: dock.edge === "top" ? 2 : dock.edge === "bottom" ? parent.height - 6 : (parent.height - height) / 2
                        radius: 2
                        color: btn.focused ? Theme.nix : Theme.dim
                        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: dock.vertical ? dock.size - 22 : 1
                Layout.preferredHeight: dock.vertical ? 1 : dock.size - 22
                Layout.alignment: Qt.AlignCenter
                Layout.leftMargin: dock.vertical ? 0 : 4
                Layout.rightMargin: dock.vertical ? 0 : 4
                Layout.topMargin: dock.vertical ? 4 : 0
                Layout.bottomMargin: dock.vertical ? 4 : 0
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
                    font.pixelSize: dock.merged ? 18 : 24
                }
            }
        }
    }

    // Nombre de la app bajo el ratón, al lado del dock que da a la pantalla
    PopupWindow {
        id: tip
        property string text: ""
        property Item target: null
        visible: target !== null && text !== ""
        readonly property int side: dock.edge === "top" ? Edges.Bottom : dock.edge === "left" ? Edges.Right
                                  : dock.edge === "right" ? Edges.Left : Edges.Top
        anchor.item: target
        anchor.edges: side
        anchor.gravity: side
        anchor.margins.top: dock.edge === "bottom" ? -8 : 0
        anchor.margins.bottom: dock.edge === "top" ? -8 : 0
        anchor.margins.left: dock.edge === "right" ? -8 : 0
        anchor.margins.right: dock.edge === "left" ? -8 : 0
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
        Layout.preferredWidth: dock.btn
        Layout.preferredHeight: dock.btn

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
