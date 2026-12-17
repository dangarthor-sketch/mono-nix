import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Bluetooth

// Menús desplegables de la barra: volumen, wifi, bluetooth, CPU, RAM, disco y fondos.
// Ocupa toda la pantalla (transparente) para cerrarse al hacer clic fuera.
PanelWindow {
    id: panel
    required property var modelData
    screen: modelData

    visible: Ui.popup !== "" && Ui.popupScreen === modelData.name
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    onVisibleChanged: {
        pskFor = null;
        pskInput.text = "";
        if (!visible && Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.discovering = false;
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    // ── Piezas comunes ──
    component Label: Text {
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize + 2
        verticalAlignment: Text.AlignVCenter
    }

    component Title: RowLayout {
        property string text
        property bool checked: false
        property bool showToggle: true
        signal toggled()
        Layout.fillWidth: true
        Label { text: parent.text; font.bold: true; font.pixelSize: Theme.fontSize + 4; Layout.fillWidth: true }
        Switch { visible: parent.showToggle; checked: parent.checked; onToggled: parent.toggled() }
    }

    component Switch: Rectangle {
        id: swRoot
        property bool checked: false
        signal toggled()
        implicitWidth: 38; implicitHeight: 20; radius: 10
        color: checked ? Theme.nixDark : Theme.faint
        Rectangle {
            width: 14; height: 14; radius: 7
            y: 3; x: swRoot.checked ? swRoot.width - width - 3 : 3
            color: Theme.fg
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: swRoot.toggled() }
    }

    component Slider: Item {
        id: sl
        property real value: 0      // 0..1
        property string icon
        property bool muted: false
        signal moved(real v)
        signal iconClicked()
        Layout.fillWidth: true
        implicitHeight: 28
        Label {
            id: slIcon
            text: sl.icon
            color: sl.muted ? Theme.dim : Theme.fg
            font.pixelSize: Theme.fontSize + 6
            width: 26
            anchors.verticalCenter: parent.verticalCenter
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sl.iconClicked() }
        }
        Label {
            id: slPct
            text: Math.round(sl.value * 100) + "%"
            color: Theme.dim
            width: 40
            horizontalAlignment: Text.AlignRight
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        }
        Item {
            id: track
            anchors { left: slIcon.right; right: slPct.left; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
            height: 20
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 6; radius: 3
                color: Theme.faint
                Rectangle {
                    width: parent.width * Math.min(1, sl.value); height: parent.height; radius: 3
                    color: sl.muted ? Theme.dim : Theme.nix
                }
            }
            Rectangle {
                width: 14; height: 14; radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: track.width * Math.min(1, sl.value) - width / 2
                color: Theme.fg
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                function set(mx) { sl.moved(Math.max(0, Math.min(1, mx / track.width))); }
                onPressed: mouse => set(mouse.x)
                onPositionChanged: mouse => { if (pressed) set(mouse.x); }
                onWheel: wheel => sl.moved(Math.max(0, Math.min(1, sl.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
    }

    component ListRow: Rectangle {
        id: rowRoot
        property string icon
        property string text
        property string sub
        property bool active: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 34
        radius: 8
        color: rowMa.containsMouse ? Theme.surface : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
            spacing: 10
            Label { text: rowRoot.icon; color: rowRoot.active ? Theme.nix : Theme.dim; font.pixelSize: Theme.fontSize + 5 }
            Label {
                text: rowRoot.text
                color: rowRoot.active ? Theme.nix : Theme.fg
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Label { text: rowRoot.sub; color: Theme.dim; font.pixelSize: Theme.fontSize }
        }
        MouseArea {
            id: rowMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rowRoot.clicked()
        }
    }

    component Button: Rectangle {
        id: btn
        property string text
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 30
        radius: 8
        color: btnMa.containsMouse ? Theme.faint : Theme.surface
        border.color: Theme.line
        Label { anchors.centerIn: parent; text: btn.text; color: Theme.dim }
        MouseArea { id: btnMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
    }

    component Sep: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }

    // Botón grande de Herramientas: icono y texto debajo
    component ToolBtn: Rectangle {
        id: tb
        property string icon
        property string text
        property bool danger: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 58
        radius: 10
        color: tbMa.containsMouse ? (danger ? "#33ff3b30" : Theme.faint) : Theme.surface
        border.color: danger ? Theme.red : Theme.line
        Column {
            anchors.centerIn: parent
            spacing: 3
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: tb.icon; color: tb.danger ? Theme.red : Theme.nix; font.pixelSize: Theme.fontSize + 10 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: tb.text; font.pixelSize: Theme.fontSize }
        }
        MouseArea { id: tbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tb.clicked() }
    }

    component Small: Text {
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        verticalAlignment: Text.AlignVCenter
    }

    // Cabecera de CPU/RAM/disco: título a la izquierda, cifra grande a la derecha
    component Header: RowLayout {
        property string text
        property string value
        Layout.fillWidth: true
        Label { text: parent.text; font.bold: true; font.pixelSize: Theme.fontSize + 4; Layout.fillWidth: true }
        Label { text: parent.value; color: Theme.nix; font.bold: true; font.pixelSize: Theme.fontSize + 4 }
    }

    // Gráfica de los últimos 2 minutos (una o dos series)
    component Graph: Rectangle {
        id: gr
        property var values: []
        property var values2: []          // segunda serie opcional (escritura del disco)
        property real maxValue: 100       // 0 = escala automática
        property color stroke: Theme.nix
        property color stroke2: Theme.fg
        Layout.fillWidth: true
        implicitHeight: 64
        radius: 8
        color: Theme.surface
        border.color: Theme.line
        onValuesChanged: cv.requestPaint()
        Canvas {
            id: cv
            anchors.fill: parent
            anchors.margins: 1
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width, h = height, n = SysInfo.histLen;
                ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.05);
                ctx.lineWidth = 1;
                for (let i = 1; i < 4; i++) {
                    const y = Math.round(h * i / 4) + 0.5;
                    ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(w, y); ctx.stroke();
                }
                const all = gr.values.concat(gr.values2);
                const mx = gr.maxValue > 0 ? gr.maxValue : Math.max(1, ...all) * 1.15;
                const line = (v, col, fill) => {
                    if (v.length < 2) return;
                    const x = i => w - (v.length - 1 - i) * w / (n - 1);
                    const y = val => h - 2 - Math.min(1, val / mx) * (h - 6);
                    ctx.beginPath();
                    ctx.moveTo(x(0), y(v[0]));
                    for (let i = 1; i < v.length; i++) ctx.lineTo(x(i), y(v[i]));
                    ctx.strokeStyle = col;
                    ctx.lineWidth = 1.5;
                    ctx.stroke();
                    if (fill) {
                        ctx.lineTo(x(v.length - 1), h);
                        ctx.lineTo(x(0), h);
                        ctx.closePath();
                        ctx.fillStyle = Qt.rgba(col.r, col.g, col.b, 0.16);
                        ctx.fill();
                    }
                };
                line(gr.values, gr.stroke, true);
                line(gr.values2, gr.stroke2, false);
            }
        }
    }

    // Barra de uso con texto encima
    component Meter: ColumnLayout {
        id: mt
        property string text
        property string value
        property real frac: 0
        property color barColor: Theme.nix
        Layout.fillWidth: true
        spacing: 3
        RowLayout {
            Layout.fillWidth: true
            Label { text: mt.text; Layout.fillWidth: true; elide: Text.ElideRight }
            Small { text: mt.value }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: Theme.faint
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, mt.frac))
                height: parent.height
                radius: 3
                color: mt.frac > 0.9 ? Theme.red : mt.barColor
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }
    }

    // Proceso: nombre, barrita y cifra
    component ProcRow: RowLayout {
        id: pr
        property string name
        property string value
        property real frac: 0
        Layout.fillWidth: true
        spacing: 8
        Label { text: pr.name; Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: Theme.fontSize + 1 }
        Rectangle {
            implicitWidth: 60; implicitHeight: 4; radius: 2
            color: Theme.faint
            Rectangle { width: parent.width * Math.max(0.02, Math.min(1, pr.frac)); height: parent.height; radius: 2; color: Theme.nix }
        }
        Small { text: pr.value; Layout.preferredWidth: 58; horizontalAlignment: Text.AlignRight }
    }

    // Nombre legible de una salida/entrada (a veces todas se llaman igual)
    function nodeName(n) {
        if (!n) return "";
        const id = n.name || "";
        if (id.indexOf("max98927") >= 0 || id.indexOf("max98357") >= 0 || id.indexOf("rt1015") >= 0) return Tr.t("Altavoces");
        if (id.indexOf("da7219") >= 0) return Tr.t("Auriculares / micrófono (jack)");
        if (id.indexOf("hdaudio") >= 0 || id.indexOf("hdmi") >= 0) return "HDMI / DisplayPort";
        if (id.indexOf("dmic") >= 0) return Tr.t("Micrófono interno");
        if (id.indexOf("bluez") >= 0) return n.description || n.nickname || id;
        return n.description || n.nickname || id;
    }

    function settings(cmd) {
        Ui.popup = "";
        Quickshell.execDetached(cmd);
    }

    // ── Clic fuera = cerrar ──
    MouseArea {
        anchors.fill: parent
        onClicked: Ui.popup = ""
    }

    // ── Tarjeta ──
    Rectangle {
        id: card
        width: Ui.popup === "wall" ? 440 : ["cpu", "ram", "disk", "tools"].indexOf(Ui.popup) >= 0 ? 340 : 320
        height: content.implicitHeight + 28
        // Junto a la barra, sin tapar el dock si está en el mismo borde
        y: Ui.barPos === "top" ? Ui.reservedTop + 8 : panel.height - Ui.reservedBottom - 8 - height
        // ...y sin tapar el dock si está a un lado
        x: Math.max(Ui.reservedLeft + 8, Math.min(panel.width - Ui.reservedRight - width - 8, Ui.popupX - width / 2))
        radius: 14
        color: Theme.bg
        border.color: Theme.line

        focus: true
        Keys.onEscapePressed: Ui.popup = ""

        MouseArea { anchors.fill: parent }   // no cerrar al hacer clic dentro

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8

            // ════════ Volumen ════════
            ColumnLayout {
                visible: Ui.popup === "volume"
                Layout.fillWidth: true
                spacing: 8
                readonly property var sink: Pipewire.defaultAudioSink
                readonly property var source: Pipewire.defaultAudioSource

                Title { text: Tr.t("Sonido"); showToggle: false }

                Label { text: Tr.t("Salida"); color: Theme.dim; font.pixelSize: Theme.fontSize }
                Slider {
                    readonly property var a: parent.sink && parent.sink.audio ? parent.sink.audio : null
                    value: a ? a.volume : 0
                    muted: !a || a.muted
                    icon: muted ? "󰝟" : value > 0.5 ? "󰕾" : value > 0 ? "󰖀" : "󰕿"
                    onMoved: v => { if (a) { a.volume = v; if (a.muted && v > 0) a.muted = false; } }
                    onIconClicked: if (a) a.muted = !a.muted
                }
                Label {
                    visible: parent.sink !== null
                    text: panel.nodeName(parent.sink)
                    color: Theme.faint
                    font.pixelSize: Theme.fontSize
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label { text: Tr.t("Micrófono"); color: Theme.dim; font.pixelSize: Theme.fontSize; visible: parent.source !== null }
                Slider {
                    visible: parent.source !== null
                    readonly property var a: parent.source && parent.source.audio ? parent.source.audio : null
                    value: a ? a.volume : 0
                    muted: !a || a.muted
                    icon: muted ? "󰍭" : "󰍬"
                    onMoved: v => { if (a) { a.volume = v; if (a.muted && v > 0) a.muted = false; } }
                    onIconClicked: if (a) a.muted = !a.muted
                }

                // Elegir salida
                Sep {}
                Label { text: Tr.t("Dispositivo de salida"); color: Theme.dim; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
                    delegate: ListRow {
                        required property var modelData
                        icon: "󰓃"
                        text: panel.nodeName(modelData)
                        active: Pipewire.defaultAudioSink === modelData
                        onClicked: Pipewire.preferredDefaultAudioSink = modelData
                    }
                }
                Button { text: Tr.t("Mezclador avanzado (pavucontrol)"); onClicked: panel.settings(["pavucontrol"]) }
            }

            // ════════ Wifi ════════
            ColumnLayout {
                id: wifi
                visible: Ui.popup === "wifi"
                Layout.fillWidth: true
                spacing: 6
                readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
                readonly property var nets: dev
                    ? dev.networks.values.slice().sort((a, b) =>
                          (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
                    : []

                // Escanear sólo mientras el menú está abierto
                Binding {
                    when: wifi.dev !== null
                    target: wifi.dev
                    property: "scannerEnabled"
                    value: panel.visible && Ui.popup === "wifi"
                }

                Title {
                    text: "Wi-Fi"
                    checked: Networking.wifiEnabled
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                }

                Label {
                    visible: !Networking.wifiEnabled || !wifi.dev
                    text: !wifi.dev ? Tr.t("No hay adaptador wifi") : Tr.t("Wi-Fi desactivado")
                    color: Theme.dim
                }

                Flickable {
                    visible: Networking.wifiEnabled && wifi.dev !== null
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(netCol.implicitHeight, 300)
                    contentHeight: netCol.implicitHeight
                    clip: true
                    ColumnLayout {
                        id: netCol
                        width: parent.width
                        spacing: 2
                        Repeater {
                            model: wifi.nets
                            delegate: ColumnLayout {
                                required property var modelData
                                readonly property var net: modelData
                                readonly property bool secured: net.security !== WifiSecurityType.Open
                                                             && net.security !== WifiSecurityType.Owe
                                Layout.fillWidth: true
                                spacing: 4
                                ListRow {
                                    readonly property real s: net.signalStrength
                                    icon: s > 0.75 ? "󰤨" : s > 0.5 ? "󰤥" : s > 0.25 ? "󰤢" : "󰤟"
                                    text: net.name
                                    sub: net.stateChanging ? "…"
                                       : net.connected ? Tr.t("Conectado")
                                       : (parent.secured ? "󰌾" : "")
                                    active: net.connected
                                    onClicked: {
                                        if (net.connected) net.disconnect();
                                        else if (net.known || !parent.secured) net.connect();
                                        else { panel.pskFor = net; pskInput.text = ""; }
                                    }
                                }
                                // Contraseña para redes nuevas
                                Rectangle {
                                    visible: panel.pskFor === net
                                    Layout.fillWidth: true
                                    implicitHeight: 30
                                    radius: 8
                                    color: Theme.surface
                                    border.color: Theme.nixDark
                                    TextInput {
                                        id: pskField
                                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 2
                                        echoMode: TextInput.Password
                                        text: pskInput.text
                                        onTextEdited: pskInput.text = text
                                        Component.onCompleted: if (visible) forceActiveFocus()
                                        onVisibleChanged: if (visible) forceActiveFocus()
                                        Keys.onReturnPressed: { net.connectWithPsk(text); panel.pskFor = null; }
                                        Keys.onEscapePressed: panel.pskFor = null
                                        Text {
                                            visible: parent.text === ""
                                            text: Tr.t("Contraseña (Intro para conectar)")
                                            color: Theme.faint
                                            font: parent.font
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Sep {}
                Button {
                    text: Tr.t("Más ajustes de red")
                    onClicked: panel.settings(["systemsettings", "kcm_networkmanagement"])
                }
            }

            // ════════ Bluetooth ════════
            ColumnLayout {
                id: bt
                visible: Ui.popup === "bluetooth"
                Layout.fillWidth: true
                spacing: 6
                readonly property var adapter: Bluetooth.defaultAdapter
                readonly property bool on: adapter !== null && adapter.enabled
                readonly property var devs: adapter
                    ? adapter.devices.values.filter(d => d.paired || d.connected || d.deviceName !== "")
                          .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)
                                          || a.name.localeCompare(b.name))
                    : []

                Title {
                    text: "Bluetooth"
                    checked: bt.on
                    onToggled: if (bt.adapter) bt.adapter.enabled = !bt.adapter.enabled
                }

                Label {
                    visible: !bt.on
                    text: bt.adapter ? Tr.t("Bluetooth desactivado") : Tr.t("No hay adaptador bluetooth")
                    color: Theme.dim
                }

                Flickable {
                    visible: bt.on
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(btCol.implicitHeight, 300)
                    contentHeight: btCol.implicitHeight
                    clip: true
                    ColumnLayout {
                        id: btCol
                        width: parent.width
                        spacing: 2
                        Label {
                            visible: bt.devs.length === 0
                            text: Tr.t("Sin dispositivos. Pulsa «Buscar».")
                            color: Theme.dim
                        }
                        Repeater {
                            model: bt.devs
                            delegate: ListRow {
                                required property var modelData
                                readonly property var d: modelData
                                icon: d.icon.indexOf("audio") >= 0 || d.icon.indexOf("headset") >= 0 ? "󰋋"
                                    : d.icon.indexOf("mouse") >= 0 ? "󰍽"
                                    : d.icon.indexOf("keyboard") >= 0 ? "󰌌"
                                    : d.icon.indexOf("phone") >= 0 ? "󰏲" : "󰂯"
                                text: d.name || d.address
                                active: d.connected
                                sub: d.pairing || d.state === BluetoothDeviceState.Connecting ? "…"
                                   : d.connected ? (d.batteryAvailable ? Math.round(d.battery * 100) + "%" : Tr.t("Conectado"))
                                   : d.paired ? "" : Tr.t("Nuevo")
                                onClicked: {
                                    if (d.connected) d.disconnect();
                                    else if (d.paired) d.connect();
                                    else { d.trusted = true; d.pair(); }
                                }
                            }
                        }
                    }
                }
                Sep {}
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Button {
                        visible: bt.on
                        text: bt.adapter && bt.adapter.discovering ? Tr.t("Buscando…") : Tr.t("Buscar")
                        onClicked: if (bt.adapter) bt.adapter.discovering = !bt.adapter.discovering
                    }
                    Button { text: Tr.t("Más ajustes"); onClicked: panel.settings(["systemsettings", "kcm_bluetooth"]) }
                }
            }

            // ════════ Fondos de pantalla ════════
            ColumnLayout {
                id: wall
                visible: Ui.popup === "wall"
                Layout.fillWidth: true
                spacing: 8
                property string tab: "all"
                readonly property var list: tab === "img" ? Wallpapers.images : tab === "vid" ? Wallpapers.videos : Wallpapers.all
                onVisibleChanged: if (visible) Wallpapers.refresh()

                Header {
                    text: Tr.t("Fondo de pantalla")
                    value: Wallpapers.all.length > 0 ? String(Wallpapers.all.length) : ""
                }

                // Pestañas
                Row {
                    spacing: 6
                    Repeater {
                        model: [
                            { key: "all", label: Tr.t("Todos") },
                            { key: "img", label: Tr.t("Fotos") + "  " + Wallpapers.images.length },
                            { key: "vid", label: "󰕧 " + Tr.t("Animados") + "  " + Wallpapers.videos.length }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool on: wall.tab === modelData.key
                            width: tabLabel.implicitWidth + 20
                            height: 26
                            radius: 13
                            color: on ? Theme.nixDark : tabMa.containsMouse ? Theme.faint : Theme.surface
                            border.color: on ? Theme.nix : Theme.line
                            Label { id: tabLabel; anchors.centerIn: parent; text: parent.modelData.label; font.pixelSize: Theme.fontSize + 1 }
                            MouseArea { id: tabMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wall.tab = parent.modelData.key }
                        }
                    }
                }

                // Miniaturas
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(wallGrid.implicitHeight, 330)
                    contentHeight: wallGrid.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Grid {
                        id: wallGrid
                        width: parent.width
                        columns: 3
                        spacing: 8
                        readonly property real cw: (width - spacing * (columns - 1)) / columns
                        Repeater {
                            model: wall.list
                            delegate: Rectangle {
                                id: wp
                                required property var modelData
                                readonly property bool on: Wallpapers.isCurrent(modelData.path)
                                width: wallGrid.cw
                                height: width * 9 / 16
                                radius: 10
                                color: Theme.surface
                                border.width: on ? 2 : 1
                                border.color: on ? Theme.nix : wpMa.containsMouse ? Theme.dim : Theme.line
                                ClippingRectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: 8
                                    color: "transparent"
                                    Image {
                                        anchors.fill: parent
                                        source: wp.modelData.video ? (wp.modelData.thumb !== "" ? "file://" + wp.modelData.thumb : "")
                                                                   : "file://" + wp.modelData.path
                                        sourceSize.width: 280
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        scale: wpMa.containsMouse ? 1.06 : 1
                                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                    }
                                    // Marca de fondo animado
                                    Rectangle {
                                        visible: wp.modelData.video
                                        anchors { left: parent.left; bottom: parent.bottom; margins: 5 }
                                        width: 22; height: 22; radius: 11
                                        color: "#cc0a0a0a"
                                        Label { anchors.centerIn: parent; text: "󰐊"; color: Theme.nix; font.pixelSize: 12 }
                                    }
                                }
                                Rectangle {
                                    visible: wp.on
                                    anchors { right: parent.right; top: parent.top; margins: 6 }
                                    width: 18; height: 18; radius: 9
                                    color: Theme.nix
                                    Label { anchors.centerIn: parent; text: "󰄬"; color: Theme.bg; font.pixelSize: 11; font.bold: true }
                                }
                                MouseArea {
                                    id: wpMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Wallpapers.set(wp.modelData.path)
                                }
                            }
                        }
                    }
                }

                Small {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    visible: wall.list.length === 0 || (wall.tab !== "img" && !Wallpapers.canAnimate) || wall.tab === "vid"
                    color: wall.tab !== "img" && !Wallpapers.canAnimate ? Theme.red : Theme.dim
                    text: wall.tab !== "img" && !Wallpapers.canAnimate
                        ? Tr.t("Para los fondos animados falta mpvpaper: reconstruye el sistema.")
                        : wall.tab === "vid"
                        ? Tr.t("Pon vídeos (MP4, WebM…) o GIF en %1. Van sin sonido y en bucle; gastan algo de procesador y batería.").arg(Wallpapers.short(Wallpapers.videosDir))
                        : Tr.t("Pon imágenes en %1.").arg(Wallpapers.short(Wallpapers.picturesDir))
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Button {
                        text: Tr.t("Abrir carpeta")
                        onClicked: panel.settings(["dolphin", wall.tab === "vid" ? Wallpapers.videosDir : Wallpapers.picturesDir])
                    }
                    Button { text: Tr.t("Apariencia"); onClicked: Ui.openSettings("look") }
                }
            }

            // ════════ Herramientas: capturas, grabación, color y portapapeles ════════
            ColumnLayout {
                id: tools
                visible: Ui.popup === "tools"
                Layout.fillWidth: true
                spacing: 8
                property var clips: []
                readonly property bool want: panel.visible && Ui.popup === "tools"
                onWantChanged: if (want) clipGet.running = true
                Process {
                    id: clipGet
                    command: ["sh", "-c", "cliphist list 2>/dev/null | head -n 25"]
                    stdout: StdioCollector {
                        onStreamFinished: tools.clips = text.split("\n").filter(l => l.indexOf("\t") > 0)
                            .map(l => ({ line: l, text: l.slice(l.indexOf("\t") + 1).replace(/\s+/g, " ").trim() }))
                    }
                }
                Timer { id: clipRefresh; interval: 300; onTriggered: clipGet.running = true }

                Title { text: Tr.t("Herramientas"); showToggle: false }

                Small { text: Tr.t("Captura (se guarda y se copia)") }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    ToolBtn { icon: "\u{F019E}"; text: Tr.t("Zona"); onClicked: Ui.tool("shot-area") }
                    ToolBtn { icon: "\u{F0379}"; text: Tr.t("Pantalla"); onClicked: Ui.tool("shot-screen") }
                    ToolBtn { icon: "\u{F05AF}"; text: Tr.t("Ventana"); onClicked: Ui.tool("shot-window") }
                }

                Small { text: Ui.recording ? Tr.t("Grabando… %1").arg(Ui.recordTime) : Tr.t("Grabar la pantalla (vídeo sin sonido)") }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    ToolBtn { visible: !Ui.recording; icon: "\u{F044A}"; text: Tr.t("Grabar zona"); onClicked: Ui.tool("rec-area") }
                    ToolBtn { visible: !Ui.recording; icon: "\u{F0567}"; text: Tr.t("Grabar pantalla"); onClicked: Ui.tool("rec-screen") }
                    ToolBtn { visible: Ui.recording; danger: true; icon: "\u{F04DB}"; text: Tr.t("Detener (%1)").arg(Ui.recordTime); onClicked: Ui.tool("rec-stop") }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    ToolBtn { icon: "\u{F020A}"; text: Tr.t("Color"); onClicked: Ui.tool("color") }
                    ToolBtn { icon: "\u{F056E}"; text: Tr.t("Vista general"); onClicked: Ui.tool("overview") }
                    ToolBtn { icon: "\u{F030C}"; text: Tr.t("Atajos"); onClicked: Ui.tool("keys") }
                }

                Sep {}
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: Tr.t("Portapapeles"); font.bold: true; Layout.fillWidth: true }
                    Small {
                        visible: tools.clips.length > 0
                        text: Tr.t("Borrar todo")
                        color: clearMa.containsMouse ? Theme.red : Theme.dim
                        MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Quickshell.execDetached(["cliphist", "wipe"]); clipRefresh.restart(); } }
                    }
                }
                Small { visible: tools.clips.length === 0; text: Tr.t("Vacío. Lo que copies aparecerá aquí; clic para volver a copiarlo.") ; Layout.fillWidth: true; wrapMode: Text.Wrap }
                Flickable {
                    visible: tools.clips.length > 0
                    Layout.fillWidth: true
                    implicitHeight: Math.min(clipCol.implicitHeight, 240)
                    contentHeight: clipCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ColumnLayout {
                        id: clipCol
                        width: parent.width
                        spacing: 2
                        Repeater {
                            model: tools.clips
                            delegate: Rectangle {
                                id: clipRow
                                required property var modelData
                                readonly property bool image: modelData.text.indexOf("[[ binary data") === 0
                                Layout.fillWidth: true
                                implicitHeight: 30
                                radius: 6
                                color: clipMa.containsMouse ? Theme.surface : "transparent"
                                MouseArea {
                                    id: clipMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", clipRow.modelData.line]);
                                        Ui.popup = "";
                                    }
                                }
                                RowLayout {
                                    anchors { fill: parent; leftMargin: 8; rightMargin: 4 }
                                    spacing: 6
                                    Label {
                                        text: (clipRow.image ? "\u{F02E9}  " + Tr.t("Imagen") + " " + clipRow.modelData.text.replace(/^\[\[ binary data /, "").replace(/ \]\]$/, "") : clipRow.modelData.text)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                        font.pixelSize: Theme.fontSize + 1
                                        color: clipRow.image ? Theme.dim : Theme.fg
                                    }
                                    Small {
                                        text: "\u{F0156}"
                                        visible: clipMa.containsMouse || delMa.containsMouse
                                        color: delMa.containsMouse ? Theme.red : Theme.dim
                                        font.pixelSize: Theme.fontSize + 3
                                        MouseArea { id: delMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: { Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist delete', "sh", clipRow.modelData.line]); clipRefresh.restart(); } }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ════════ CPU ════════
            ColumnLayout {
                visible: Ui.popup === "cpu"
                Layout.fillWidth: true
                spacing: 8

                Header { text: Tr.t("Procesador"); value: Math.round(SysInfo.cpu) + " %" }
                Graph { values: SysInfo.cpuHist }
                Small {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: [
                        SysInfo.freq > 0 ? (SysInfo.freq / 1000).toFixed(1) + " GHz" : "",
                        SysInfo.temp >= 0 ? Math.round(SysInfo.temp) + " °C" : "",
                        Tr.t("carga %1").arg(SysInfo.load.map(x => x.toFixed(1)).join(" · "))
                    ].filter(x => x !== "").join("   ")
                }
                Small { text: Tr.t("Encendido desde hace %1").arg(SysInfo.uptime) }

                Small { text: Tr.t("%1 núcleos").arg(SysInfo.cores.length); visible: SysInfo.cores.length > 0 }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    visible: SysInfo.cores.length > 0
                    Row {
                        id: coreRow
                        anchors.fill: parent
                        spacing: 3
                        readonly property real bw: (width - spacing * (SysInfo.cores.length - 1)) / Math.max(1, SysInfo.cores.length)
                        Repeater {
                            model: SysInfo.cores
                            delegate: Rectangle {
                                required property real modelData
                                width: coreRow.bw
                                height: coreRow.height
                                radius: 3
                                color: Theme.surface
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: Math.max(2, parent.height * parent.modelData / 100)
                                    radius: 3
                                    color: parent.modelData > 85 ? Theme.red : Theme.nix
                                    Behavior on height { NumberAnimation { duration: 300 } }
                                }
                            }
                        }
                    }
                }

                Sep {}
                Small { text: Tr.t("Lo que más procesador usa") }
                Repeater {
                    model: SysInfo.topCpu
                    delegate: ProcRow {
                        required property var modelData
                        name: modelData.name
                        frac: modelData.cpu / 100
                        value: modelData.cpu.toFixed(1) + " %"
                    }
                }
                Small { visible: SysInfo.topCpu.length === 0; text: Tr.t("Midiendo…") }
                Button { text: Tr.t("Monitor del sistema"); onClicked: panel.settings(["missioncenter"]) }
            }

            // ════════ RAM ════════
            ColumnLayout {
                visible: Ui.popup === "ram"
                Layout.fillWidth: true
                spacing: 8

                Header {
                    text: Tr.t("Memoria")
                    value: SysInfo.memUsed.toFixed(1) + " / " + SysInfo.memTotal.toFixed(1) + " GB"
                }
                Graph { values: SysInfo.memHist }
                Meter {
                    text: Tr.t("En uso por los programas")
                    value: Math.round(100 * SysInfo.memUsed / Math.max(0.01, SysInfo.memTotal)) + " %"
                    frac: SysInfo.memUsed / Math.max(0.01, SysInfo.memTotal)
                }
                Meter {
                    text: Tr.t("Caché (se libera sola si hace falta)")
                    value: SysInfo.memCache.toFixed(1) + " GB"
                    frac: SysInfo.memCache / Math.max(0.01, SysInfo.memTotal)
                    barColor: Theme.dim
                }
                Meter {
                    visible: SysInfo.swapTotal > 0
                    text: Tr.t("Intercambio (swap)")
                    value: SysInfo.swapUsed.toFixed(1) + " / " + SysInfo.swapTotal.toFixed(1) + " GB"
                    frac: SysInfo.swapUsed / Math.max(0.01, SysInfo.swapTotal)
                }

                Sep {}
                Small { text: Tr.t("Lo que más memoria usa") }
                Repeater {
                    model: SysInfo.topMem
                    delegate: ProcRow {
                        required property var modelData
                        name: modelData.name + (modelData.count > 1 ? "  ×" + modelData.count : "")
                        frac: modelData.mem / Math.max(0.01, SysInfo.memTotal)
                        value: modelData.mem >= 1 ? modelData.mem.toFixed(1) + " GB" : Math.round(modelData.mem * 1024) + " MB"
                    }
                }
                Small { visible: SysInfo.topMem.length === 0; text: Tr.t("Midiendo…") }
                Button { text: Tr.t("Monitor del sistema"); onClicked: panel.settings(["missioncenter"]) }
            }

            // ════════ Disco ════════
            ColumnLayout {
                visible: Ui.popup === "disk"
                Layout.fillWidth: true
                spacing: 8

                Header { text: Tr.t("Almacenamiento"); value: Math.round(SysInfo.disk) + " %" }
                Repeater {
                    model: SysInfo.disks
                    delegate: Meter {
                        required property var modelData
                        text: (modelData.mount === "/" ? Tr.t("Sistema y archivos")
                               : modelData.mount === "/boot" ? Tr.t("Arranque") : modelData.mount)
                              + "  ·  " + modelData.dev.replace("/dev/", "")
                        value: Tr.t("%1 de %2").arg(SysInfo.fmt(modelData.used)).arg(SysInfo.fmt(modelData.size))
                        frac: modelData.pct / 100
                    }
                }
                Small { visible: SysInfo.disks.length === 0; text: Tr.t("Midiendo…") }

                Sep {}
                RowLayout {
                    Layout.fillWidth: true
                    Small { text: Tr.t("Actividad de %1").arg(SysInfo.rootDisk); Layout.fillWidth: true }
                    Small { text: "↓ " + SysInfo.fmt(SysInfo.readRate) + "/s"; color: Theme.nix }
                    Small { text: "↑ " + SysInfo.fmt(SysInfo.writeRate) + "/s"; color: Theme.fg }
                }
                Graph { values: SysInfo.readHist; values2: SysInfo.writeHist; maxValue: 0 }
                Small { text: Tr.t("Azul: lectura · Blanco: escritura") }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Button { text: Tr.t("¿Qué ocupa espacio?"); onClicked: Ui.openSettings("storage") }
                    Button { text: Tr.t("Programas"); onClicked: Ui.openSettings("apps") }
                }
            }
        }
    }

    // Red a la que se está metiendo contraseña
    property var pskFor: null
    QtObject { id: pskInput; property string text: "" }
}
