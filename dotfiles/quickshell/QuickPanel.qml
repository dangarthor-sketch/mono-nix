import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Bluetooth

// Menús desplegables de la barra: volumen, wifi y bluetooth.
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
        width: 320
        height: content.implicitHeight + 28
        y: Theme.barHeight + 6
        x: Math.max(8, Math.min(panel.width - width - 8, Ui.popupX - width / 2))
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
                    onClicked: panel.settings(["kitty", "-e", "nmtui"])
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
                    Button { text: Tr.t("Más ajustes"); onClicked: panel.settings(["kitty", "-e", "bluetoothctl"]) }
                }
            }
        }
    }

    // Red a la que se está metiendo contraseña
    property var pskFor: null
    QtObject { id: pskInput; property string text: "" }
}
