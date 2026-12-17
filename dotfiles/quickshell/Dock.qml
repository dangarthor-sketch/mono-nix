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
    // La ventana no se mueve nunca: va pegada a su borde y mide el dock más su
    // separación. Lo que se desliza es la pastilla dentro de ella (lo pinta la
    // GPU, fluido); moverla con márgenes obligaba a niri a recolocar la
    // ventana en cada fotograma y la animación iba a saltos.
    readonly property int thick: merged ? size : size + gap
    margins {
        left: merged ? Ui.barLeftEnd + 12 : 0
    }
    implicitWidth: vertical ? thick : pill.width
    implicitHeight: vertical ? pill.height : thick
    // Solo la pastilla recibe clics (lo transparente de alrededor, no)
    mask: Region { item: pill }
    // Autoocultable: no reserva espacio, las ventanas usan toda la pantalla.
    // Si se mantiene siempre, reserva su sitio (tamaño + margen).
    exclusionMode: keep ? ExclusionMode.Auto : ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "mono-dock"   // sin la layer-rule de desenfoque antigua
    // Todo junto: capa superior (encima de la barra). Esa capa no se mueve con
    // el escritorio al cambiar de uno a otro, así que las apps se quedan quietas.
    WlrLayershell.layer: merged ? WlrLayer.Overlay : WlrLayer.Top
    // Siempre creada (crearla en cada aparición daba tirones)
    visible: true

    // ── Animación de aparecer y desaparecer ──
    // 0 = oculto, 1 = visible. El dock entra desde su borde mientras se hace
    // visible y crece un poco; al ocultarse hace lo mismo al revés.
    property real reveal: shown ? 1 : 0
    // Todo junto no se anima: se queda quieto con la barra
    Behavior on reveal {
        enabled: !dock.merged
        NumberAnimation { duration: dock.shown ? 320 : 220; easing.type: dock.shown ? Easing.OutQuint : Easing.InCubic }
    }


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
                                      || workspaceEmpty || Ui.launcherOpen || keep || appMenu.visible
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
    onShownChanged: if (!shown) tip.target = null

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

    // ── Reordenar arrastrando las apps fijadas ──
    // Mientras se arrastra, el icono sigue al ratón y los demás se apartan;
    // al soltar se guarda el orden nuevo (Settings.movePin).
    property int dragIndex: -1
    property real dragDelta: 0
    readonly property int pinnedCount: items.filter(i => i.pinned).length
    readonly property real step: btn + 4
    readonly property int dragShift: dragIndex < 0 ? 0
        : Math.max(-dragIndex, Math.min(pinnedCount - 1 - dragIndex, Math.round(dragDelta / step)))
    // Desplazamiento de los demás iconos fijados para dejar hueco
    function makeRoom(i) {
        if (dragIndex < 0 || i === dragIndex || i >= pinnedCount) return 0;
        if (dragShift > 0 && i > dragIndex && i <= dragIndex + dragShift) return -step;
        if (dragShift < 0 && i < dragIndex && i >= dragIndex + dragShift) return step;
        return 0;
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
        // Oculto: fuera de la ventana, del lado de su borde (+ la sombra)
        readonly property real off: (1 - dock.reveal) * (dock.size + dock.gap + 8)
        x: dock.merged || !dock.vertical ? (parent.width - width) / 2
           : dock.edge === "left" ? dock.gap - off : off
        y: dock.merged || dock.vertical ? (parent.height - height) / 2
           : dock.edge === "top" ? dock.gap - off : off
        opacity: dock.merged ? 1 : 0.3 + 0.7 * dock.reveal
        layer.enabled: !dock.merged && dock.reveal > 0 && dock.reveal < 1   // una textura mientras se mueve
        width: dock.vertical ? dock.size : row.implicitWidth + 16
        height: dock.vertical ? row.implicitHeight + 16 : dock.size
        radius: 18
        // Flotante y casi opaco, sin líneas ni desenfoque (ver home/niri.nix);
        // dentro de la barra, sin fondo
        color: dock.merged ? "transparent" : Theme.dockBg

        // Sin animar el tamaño: cada paso redimensionaría la ventana (tirones)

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
                    onRightClicked: { tip.target = null; appMenu.item = modelData; appMenu.target = btn; appMenu.visible = true; }

                    draggable: modelData.pinned
                    onDragMoved: d => { dock.dragIndex = index; dock.dragDelta = d; }
                    onDropped: {
                        const sh = dock.dragShift, id = modelData.appId;
                        dock.dragIndex = -1; dock.dragDelta = 0;
                        if (sh !== 0) Settings.movePin(id, sh);
                    }
                    readonly property real offset: dock.dragIndex === index ? dock.dragDelta : dock.makeRoom(index)
                    z: dock.dragIndex === index ? 10 : 0
                    transform: Translate {
                        x: dock.vertical ? 0 : btn.offset
                        y: dock.vertical ? btn.offset : 0
                        Behavior on x { enabled: dock.dragIndex !== btn.index; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on y { enabled: dock.dragIndex !== btn.index; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }

                    IconImage {
                        anchors.centerIn: parent
                        // un poco apartado del indicador de app abierta
                        anchors.verticalCenterOffset: dock.edge === "bottom" ? -2 : dock.edge === "top" ? 2 : 0
                        anchors.horizontalCenterOffset: dock.edge === "left" ? 2 : dock.edge === "right" ? -2 : 0
                        implicitSize: Math.min(dock.btn - 6, dock.merged ? (btn.hovered ? 30 : 27)
                                                : Math.round(dock.size * (btn.hovered ? 0.68 : 0.61)))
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

    // ── Menú de clic derecho de una app: nueva ventana, fijar, mover, cerrar… ──
    PopupWindow {
        id: appMenu
        property var item: null
        property Item target: null
        readonly property var win: {
            if (!item || item.windows.length === 0) return null;
            const f = Niri.focusedWindow;
            return item.windows.find(w => f && w.id === f.id) || item.windows[0];
        }
        readonly property string pinId: item && item.entry ? item.entry.id : ""
        grabFocus: true
        visible: false
        onVisibleChanged: if (!visible) item = null
        readonly property int side: dock.edge === "top" ? Edges.Bottom : dock.edge === "left" ? Edges.Right
                                  : dock.edge === "right" ? Edges.Left : Edges.Top
        anchor.item: target
        anchor.edges: side
        anchor.gravity: side
        anchor.margins.top: dock.edge === "bottom" ? -8 : 0
        anchor.margins.bottom: dock.edge === "top" ? -8 : 0
        anchor.margins.left: dock.edge === "right" ? -8 : 0
        anchor.margins.right: dock.edge === "left" ? -8 : 0
        implicitWidth: 240
        implicitHeight: menuCol.implicitHeight + 12
        color: "transparent"

        function run(fn) { fn(); visible = false; }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: Theme.bg
            border.color: Theme.line
            ColumnLayout {
                id: menuCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    Layout.margins: 6
                    text: appMenu.item ? (appMenu.item.entry ? appMenu.item.entry.name : appMenu.item.appId) : ""
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 1
                    elide: Text.ElideRight
                }
                MenuItem {
                    visible: !!(appMenu.item && appMenu.item.entry)
                    icon: "\u{F0415}"; text: Tr.t("Nueva ventana")
                    onClicked: appMenu.run(() => appMenu.item.entry.execute())
                }
                MenuItem {
                    visible: appMenu.pinId !== ""
                    icon: Settings.isPinned(appMenu.pinId) ? "\u{F0404}" : "\u{F0403}"
                    text: Settings.isPinned(appMenu.pinId) ? Tr.t("Quitar del dock") : Tr.t("Fijar en el dock")
                    onClicked: { const id = appMenu.pinId; appMenu.run(() => Settings.togglePin(id)); }
                }
                RowLayout {
                    visible: !!(appMenu.item && appMenu.item.pinned) && dock.pinnedCount > 1
                    Layout.fillWidth: true
                    spacing: 2
                    MenuItem {
                        icon: dock.vertical ? "\u{F005D}" : "\u{F004D}"
                        text: dock.vertical ? Tr.t("Subir") : Tr.t("A la izquierda")
                        onClicked: { const id = appMenu.item.appId; appMenu.run(() => Settings.movePin(id, -1)); }
                    }
                    MenuItem {
                        icon: dock.vertical ? "\u{F0045}" : "\u{F0054}"
                        text: dock.vertical ? Tr.t("Bajar") : Tr.t("A la derecha")
                        onClicked: { const id = appMenu.item.appId; appMenu.run(() => Settings.movePin(id, 1)); }
                    }
                }
                MenuItem {
                    visible: appMenu.pinId !== ""
                    icon: "\u{F0E05}"
                    on: Settings.isAutostart(appMenu.pinId)
                    text: Settings.isAutostart(appMenu.pinId) ? Tr.t("No abrir al iniciar sesión") : Tr.t("Abrir al iniciar sesión")
                    onClicked: { const id = appMenu.pinId; appMenu.run(() => Settings.toggleAutostart(id)); }
                }

                Rectangle { visible: appMenu.win !== null; Layout.fillWidth: true; Layout.margins: 4; implicitHeight: 1; color: Theme.line }
                MenuItem {
                    visible: appMenu.win !== null
                    icon: "\u{F0293}"; text: Tr.t("Pantalla completa")
                    onClicked: { const id = String(appMenu.win.id); appMenu.run(() => Niri.action("fullscreen-window", "--id", id)); }
                }
                MenuItem {
                    visible: appMenu.win !== null
                    icon: "\u{F05B2}"
                    text: appMenu.win && appMenu.win.is_floating ? Tr.t("Volver al mosaico") : Tr.t("Ventana flotante")
                    onClicked: { const id = String(appMenu.win.id); appMenu.run(() => Niri.action("toggle-window-floating", "--id", id)); }
                }
                // Mover a otro escritorio: un botón por escritorio de esta pantalla
                RowLayout {
                    visible: appMenu.win !== null
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    spacing: 4
                    Text { text: Tr.t("Mover a"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + 1; Layout.fillWidth: true }
                    Repeater {
                        model: Niri.workspaces.filter(w => !dock.screen || w.output === dock.screen.name)
                        delegate: Rectangle {
                            id: wsBtn
                            required property var modelData
                            readonly property bool here: appMenu.win && appMenu.win.workspace_id === modelData.id
                            implicitWidth: 26; implicitHeight: 26; radius: 7
                            color: here ? Theme.nixDark : wsMa.containsMouse ? Theme.faint : Theme.surface
                            Text { anchors.centerIn: parent; text: wsBtn.modelData.name || wsBtn.modelData.idx; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + 1 }
                            MouseArea {
                                id: wsMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const id = String(appMenu.win.id), ws = String(wsBtn.modelData.name || wsBtn.modelData.idx);
                                    appMenu.run(() => Niri.action("move-window-to-workspace", "--window-id", id, "--focus", "false", ws));
                                }
                            }
                        }
                    }
                }
                MenuItem {
                    visible: appMenu.win !== null
                    icon: "\u{F0156}"; text: Tr.t("Cerrar ventana"); danger: true
                    onClicked: { const id = String(appMenu.win.id); appMenu.run(() => Niri.action("close-window", "--id", id)); }
                }
                MenuItem {
                    visible: !!(appMenu.item && appMenu.item.windows.length > 1)
                    icon: "\u{F05AD}"; text: Tr.t("Cerrar todas (%1)").arg(appMenu.item ? appMenu.item.windows.length : 0); danger: true
                    onClicked: {
                        const ids = appMenu.item.windows.map(w => String(w.id));
                        appMenu.run(() => ids.forEach(id => Niri.action("close-window", "--id", id)));
                    }
                }
            }
        }
    }

    component MenuItem: Rectangle {
        id: mi
        property string icon
        property string text
        property bool danger: false
        property bool on: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 8
        color: miMa.containsMouse ? (danger ? "#33ff3b30" : Theme.surface) : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
            spacing: 10
            Text { text: mi.icon; color: mi.danger ? Theme.red : mi.on ? Theme.nix : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize + 5 }
            Text { text: mi.text; color: mi.danger ? Theme.red : Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + 2; Layout.fillWidth: true; elide: Text.ElideRight }
        }
        MouseArea { id: miMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mi.clicked() }
    }

    component DockButton: Item {
        id: b
        property string hint: ""
        readonly property bool hovered: ma.containsMouse
        signal clicked()
        signal middleClicked()
        signal rightClicked()
        property bool draggable: false
        signal dragMoved(real delta)
        signal dropped()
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
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            property point start
            property bool dragging: false
            onPressed: mouse => { start = mapToItem(null, mouse.x, mouse.y); dragging = false; }
            onPositionChanged: mouse => {
                if (!pressed || !b.draggable || !(pressedButtons & Qt.LeftButton)) return;
                const p = mapToItem(null, mouse.x, mouse.y);
                const d = dock.vertical ? p.y - start.y : p.x - start.x;
                if (!dragging && Math.abs(d) > 8) { dragging = true; tip.target = null; }
                if (dragging) b.dragMoved(d);
            }
            onReleased: if (dragging) b.dropped()
            onCanceled: if (dragging) { dragging = false; b.dropped(); }
            onClicked: mouse => {
                if (dragging) { dragging = false; return; }   // fue un arrastre, no un clic
                mouse.button === Qt.MiddleButton ? b.middleClicked()
                    : mouse.button === Qt.RightButton ? b.rightClicked() : b.clicked();
            }
            onContainsMouseChanged: {
                if (containsMouse) { tip.text = b.hint; tip.target = b; }
                else if (tip.target === b) tip.target = null;
            }
        }
    }
}
