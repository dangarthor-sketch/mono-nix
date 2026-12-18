import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth

// Página "Ajustes" del lanzador: lo básico del sistema, sin tecnicismos.
Item {
    id: page

    property string section: "wifi"
    signal back()

    readonly property var sections: [
        { key: "wifi",    name: "Wi-Fi",            icon: "󰖩" },
        { key: "bt",      name: "Bluetooth",        icon: "󰂯" },
        { key: "sound",   name: Tr.t("Sonido"),icon: "󰕾" },
        { key: "display", name: Tr.t("Pantalla"),icon: "󰍹" },
        { key: "look",    name: Tr.t("Apariencia"),icon: "󰏘" },
        { key: "dock",    name: Tr.t("Dock e inicio"),icon: "󰀻" },
        { key: "input",   name: Tr.t("Ratón y teclado"),icon: "󰌌" },
        { key: "notif",   name: Tr.t("Notificaciones"),icon: "󰂚" },
        { key: "bar",     name: Tr.t("Barra y reloj"),icon: "󰥔" },
        { key: "power",   name: Tr.t("Energía"),icon: "󰂄" },
        { key: "apps",    name: Tr.t("Programas"),icon: "󰏗" },
        { key: "storage", name: Tr.t("Almacenamiento"),icon: "󰋊" },
        { key: "users",   name: Tr.t("Usuarios"),icon: "\u{F0849}" },
        { key: "about",   name: Tr.t("Sistema"),icon: "󱄅" }
    ]

    readonly property bool active: visible

    // Ui.openSettings("storage") desde la barra: ir a esa sección
    function takeSection() {
        if (Ui.settingsSection === "") return;
        section = Ui.settingsSection;
        Ui.settingsSection = "";
        body.contentY = 0;
    }
    Connections { target: Ui; function onSettingsSectionChanged() { page.takeSection(); } }
    Component.onCompleted: takeSection()

    readonly property string appsScript: Quickshell.shellPath("scripts/mono-apps.sh")
    readonly property string usersScript: Quickshell.shellPath("scripts/mono-users.sh")

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

    // ── Piezas ──
    component Label: Text {
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize + 2
        verticalAlignment: Text.AlignVCenter
    }
    component Hint: Label { color: Theme.dim; font.pixelSize: Theme.fontSize; wrapMode: Text.Wrap; Layout.fillWidth: true }
    component Heading: Label {
        Layout.fillWidth: true
        Layout.topMargin: 10
        color: Theme.dim
        font.pixelSize: Theme.fontSize
        font.bold: true
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1
    }

    component Switch: Rectangle {
        id: sw
        property bool checked: false
        signal toggled()
        implicitWidth: 38; implicitHeight: 20; radius: 10
        color: checked ? Theme.nixDark : Theme.faint
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {
            width: 14; height: 14; radius: 7; y: 3
            x: sw.checked ? sw.width - width - 3 : 3
            color: Theme.fg
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled() }
    }

    // Fila: texto a la izquierda, interruptor a la derecha
    component Toggle: RowLayout {
        id: tg
        property string text
        property string sub
        property bool checked
        signal toggled()
        Layout.fillWidth: true
        spacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label { text: tg.text; Layout.fillWidth: true }
            Hint { visible: tg.sub !== ""; text: tg.sub }
        }
        Switch { checked: tg.checked; onToggled: tg.toggled() }
    }

    component Slider: ColumnLayout {
        id: sl
        property string text
        property real value: 0
        property real from: 0
        property real to: 1
        property string shown: Math.round(value)
        property string icon: ""
        property bool muted: false
        signal moved(real v)
        signal iconClicked()
        Layout.fillWidth: true
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            visible: sl.text !== ""
            Label { text: sl.text; Layout.fillWidth: true }
            Label { text: sl.shown; color: Theme.dim }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label {
                visible: sl.icon !== ""
                text: sl.icon
                color: sl.muted ? Theme.dim : Theme.fg
                font.pixelSize: Theme.fontSize + 6
                Layout.preferredWidth: 24
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sl.iconClicked() }
            }
            Item {
                id: track
                Layout.fillWidth: true
                implicitHeight: 20
                readonly property real frac: Math.max(0, Math.min(1, (sl.value - sl.from) / (sl.to - sl.from)))
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 6; radius: 3
                    color: Theme.faint
                    Rectangle {
                        width: parent.width * track.frac; height: parent.height; radius: 3
                        color: sl.muted ? Theme.dim : Theme.nix
                    }
                }
                Rectangle {
                    width: 14; height: 14; radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    x: track.width * track.frac - width / 2
                    color: Theme.fg
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    function set(mx) {
                        const f = Math.max(0, Math.min(1, mx / track.width));
                        sl.moved(sl.from + f * (sl.to - sl.from));
                    }
                    onPressed: mouse => set(mouse.x)
                    onPositionChanged: mouse => { if (pressed) set(mouse.x); }
                    onWheel: wheel => {
                        const step = (sl.to - sl.from) / 20 * (wheel.angleDelta.y > 0 ? 1 : -1);
                        sl.moved(Math.max(sl.from, Math.min(sl.to, sl.value + step)));
                    }
                }
            }
            Label {
                visible: sl.text === ""
                text: sl.shown
                color: Theme.dim
                Layout.preferredWidth: 40
                horizontalAlignment: Text.AlignRight
            }
        }
    }

    // Botones de opción (uno elegido)
    component Choice: Flow {
        id: ch
        property var options: []     // [{ label, value }]
        property var current
        signal picked(var value)
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: ch.options
            delegate: Rectangle {
                required property var modelData
                readonly property bool on: String(ch.current) === String(modelData.value)
                width: chLabel.implicitWidth + 22
                height: 28
                radius: 8
                color: on ? Theme.nixDark : chMa.containsMouse ? Theme.faint : Theme.surface
                border.color: on ? Theme.nix : Theme.line
                Label {
                    id: chLabel
                    anchors.centerIn: parent
                    text: parent.modelData.label
                    font.pixelSize: Theme.fontSize + 1
                }
                MouseArea {
                    id: chMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ch.picked(parent.modelData.value)
                }
            }
        }
    }

    component ListRow: Rectangle {
        id: lr
        property string icon
        property string text
        property string sub
        property bool active: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 38
        radius: 8
        color: lrMa.containsMouse ? Theme.surface : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            spacing: 10
            Label { text: lr.icon; color: lr.active ? Theme.nix : Theme.dim; font.pixelSize: Theme.fontSize + 6 }
            Label { text: lr.text; color: lr.active ? Theme.nix : Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
            Label { text: lr.sub; color: Theme.dim; font.pixelSize: Theme.fontSize }
        }
        MouseArea { id: lrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lr.clicked() }
    }

    // Con `confirm`, el primer clic pide confirmación y el segundo (en 3 s) lo hace
    component Button: Rectangle {
        id: bt
        property string text
        property bool confirm: false
        property bool armed: false
        signal clicked()
        implicitWidth: btLabel.implicitWidth + 28
        implicitHeight: 32
        radius: 8
        color: armed ? "#33ff3b30" : btMa.containsMouse ? Theme.faint : Theme.surface
        border.color: Theme.line
        onVisibleChanged: armed = false
        Timer { id: btDisarm; interval: 3000; onTriggered: bt.armed = false }
        Label { id: btLabel; anchors.centerIn: parent; text: bt.armed ? Tr.t("%1: pulsa otra vez").arg(bt.text) : bt.text; font.pixelSize: Theme.fontSize + 1 }
        MouseArea {
            id: btMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (bt.confirm && !bt.armed) { bt.armed = true; btDisarm.restart(); return; }
                bt.armed = false;
                bt.clicked();
            }
        }
    }

    component Sep: Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4; implicitHeight: 1; color: Theme.line }

    // Barra fina de proporción (tamaños)
    component SizeBar: Rectangle {
        property real frac: 0
        property bool warn: false        // rojo si pasa del 90 % (discos)
        property color barColor: Theme.nix
        implicitHeight: 4
        radius: 2
        color: Theme.faint
        Rectangle {
            width: parent.width * Math.max(0.01, Math.min(1, parent.frac))
            height: parent.height
            radius: 2
            color: parent.warn && parent.frac > 0.9 ? Theme.red : parent.barColor
        }
    }

    // Uso de un disco: nombre, "x de y" y barra
    component DiskMeter: ColumnLayout {
        id: dm
        property string text
        property string value
        property real frac: 0
        Layout.fillWidth: true
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            Label { text: dm.text; Layout.fillWidth: true; elide: Text.ElideRight }
            Label { text: dm.value; color: Theme.dim; font.pixelSize: Theme.fontSize }
        }
        SizeBar { Layout.fillWidth: true; implicitHeight: 8; radius: 4; frac: dm.frac; warn: true }
    }

                    component AppRow: Rectangle {
                        id: ar
                        property string appId
                        readonly property var entry: { DesktopEntries.applications.values; return DesktopEntries.byId(appId); }
                        default property alias buttons: arButtons.data
                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: 8
                        color: arMa.containsMouse ? Theme.surface : "transparent"
                        MouseArea { id: arMa; anchors.fill: parent; hoverEnabled: true }
                        RowLayout {
                            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                            spacing: 10
                            IconImage { implicitSize: 24; source: Ui.iconFor(ar.entry, ar.appId) }
                            Label { text: ar.entry ? ar.entry.name : ar.appId; elide: Text.ElideRight; Layout.fillWidth: true }
                            RowLayout { id: arButtons; spacing: 4 }
                        }
                    }
                    component IconBtn: Rectangle {
                        id: ib
                        property string icon
                        property bool on: false
                        signal clicked()
                        implicitWidth: 28; implicitHeight: 28; radius: 7
                        color: ibMa.containsMouse ? Theme.faint : "transparent"
                        Label { anchors.centerIn: parent; text: ib.icon; color: ib.on ? Theme.nix : Theme.dim; font.pixelSize: Theme.fontSize + 5 }
                        MouseArea { id: ibMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ib.clicked() }
                    }


    component SearchField: Rectangle {
        id: sf
        property alias text: sfInput.text
        property string placeholder
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 8
        color: Theme.surface
        border.color: sfInput.activeFocus ? Theme.nixDark : Theme.line
        TextInput {
            id: sfInput
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 2
            clip: true
            Keys.onEscapePressed: event => { if (text !== "") { text = ""; event.accepted = true; } else event.accepted = false; }
            Text {
                visible: parent.text === ""
                text: sf.placeholder
                color: Theme.faint
                font: parent.font
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // Campo de texto (con `password`, oculta lo escrito)
    component Field: Rectangle {
        id: fd
        property alias text: fdInput.text
        property string placeholder
        property bool password: false
        signal accepted()
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 8
        color: Theme.surface
        border.color: fdInput.activeFocus ? Theme.nixDark : Theme.line
        TextInput {
            id: fdInput
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 2
            echoMode: fd.password ? TextInput.Password : TextInput.Normal
            clip: true
            Keys.onReturnPressed: fd.accepted()
            Keys.onEnterPressed: fd.accepted()
            Text {
                visible: parent.text === ""
                text: fd.placeholder
                color: Theme.faint
                font: parent.font
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ── Diseño: secciones a la izquierda, contenido a la derecha ──
    RowLayout {
        anchors.fill: parent
        spacing: 0

        ListView {
            id: nav
            Layout.preferredWidth: 180
            Layout.fillHeight: true
            Layout.topMargin: 8
            Layout.bottomMargin: 8
            clip: true
            model: page.sections
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: navItem
                required property var modelData
                readonly property bool selected: page.section === modelData.key
                width: nav.width - 16
                x: 8
                height: 36
                radius: 8
                color: selected ? Theme.surface : navMa.containsMouse ? "#121212" : "transparent"
                Rectangle {
                    visible: navItem.selected
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3; height: 16; radius: 2
                    color: Theme.nix
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    spacing: 10
                    Label { text: navItem.modelData.icon; color: navItem.selected ? Theme.nix : Theme.dim; font.pixelSize: 16 }
                    Label { Layout.fillWidth: true; text: navItem.modelData.name; color: navItem.selected ? Theme.fg : "#c8c8c8" }
                }
                MouseArea {
                    id: navMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { page.section = navItem.modelData.key; body.contentY = 0; }
                }
            }
        }

        Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Theme.line }

        Flickable {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: content.implicitHeight + 32
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: content
                x: 20
                y: 14
                width: body.width - 40
                spacing: 10

                Label {
                    text: (page.sections.find(x => x.key === page.section) || {}).name || ""
                    font.pixelSize: Theme.fontSize + 6
                    font.bold: true
                }
                Hint {
                    visible: Settings.lastError !== ""
                    text: Settings.lastError
                    color: Theme.red
                }

                // ════════ Wi-Fi ════════
                ColumnLayout {
                    id: wifi
                    visible: page.section === "wifi"
                    Layout.fillWidth: true
                    spacing: 4
                    readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
                    readonly property var nets: dev
                        ? dev.networks.values.slice().sort((a, b) =>
                              (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
                        : []
                    property var pskFor: null

                    Binding {
                        when: wifi.dev !== null
                        target: wifi.dev
                        property: "scannerEnabled"
                        value: page.active && wifi.visible
                    }

                    Toggle {
                        text: "Wi-Fi"
                        sub: !wifi.dev ? Tr.t("No hay adaptador wifi") : Networking.wifiEnabled ? Tr.t("Elige una red para conectarte") : Tr.t("Desactivado")
                        checked: Networking.wifiEnabled
                        onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                    Sep {}
                    Repeater {
                        model: Networking.wifiEnabled ? wifi.nets : []
                        delegate: ColumnLayout {
                            id: netItem
                            required property var modelData
                            readonly property var net: modelData
                            readonly property bool secured: net.security !== WifiSecurityType.Open
                                                         && net.security !== WifiSecurityType.Owe
                            Layout.fillWidth: true
                            spacing: 4
                            ListRow {
                                readonly property real sig: netItem.net.signalStrength
                                icon: sig > 0.75 ? "󰤨" : sig > 0.5 ? "󰤥" : sig > 0.25 ? "󰤢" : "󰤟"
                                text: netItem.net.name
                                sub: netItem.net.stateChanging ? "…"
                                   : netItem.net.connected ? Tr.t("Conectado")
                                   : netItem.net.known ? Tr.t("Guardada")
                                   : (netItem.secured ? "󰌾" : Tr.t("Abierta"))
                                active: netItem.net.connected
                                onClicked: {
                                    const n = netItem.net;
                                    if (n.connected) n.disconnect();
                                    else if (n.known || !netItem.secured) n.connect();
                                    else wifi.pskFor = n;
                                }
                            }
                            Rectangle {
                                visible: wifi.pskFor === netItem.net
                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: 8
                                color: Theme.surface
                                border.color: Theme.nixDark
                                TextInput {
                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize + 2
                                    echoMode: TextInput.Password
                                    onVisibleChanged: { text = ""; if (visible) forceActiveFocus(); }
                                    Keys.onReturnPressed: { netItem.net.connectWithPsk(text); wifi.pskFor = null; }
                                    Keys.onEscapePressed: wifi.pskFor = null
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
                    Hint {
                        visible: Networking.wifiEnabled && wifi.dev !== null && wifi.nets.length === 0
                        text: Tr.t("Buscando redes…")
                    }
                }

                // ════════ Bluetooth ════════
                ColumnLayout {
                    id: bt
                    visible: page.section === "bt"
                    Layout.fillWidth: true
                    spacing: 4
                    readonly property var adapter: Bluetooth.defaultAdapter
                    readonly property bool on: adapter !== null && adapter.enabled
                    readonly property var devs: adapter
                        ? adapter.devices.values.filter(d => d.paired || d.connected || d.deviceName !== "")
                              .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)
                                              || a.name.localeCompare(b.name))
                        : []

                    // Buscar dispositivos mientras se ve esta sección
                    Binding {
                        when: bt.on
                        target: bt.adapter
                        property: "discovering"
                        value: page.active && bt.visible
                    }

                    Toggle {
                        text: "Bluetooth"
                        sub: !bt.adapter ? Tr.t("No hay adaptador bluetooth") : bt.on ? Tr.t("Pulsa un dispositivo para conectarlo o emparejarlo") : Tr.t("Desactivado")
                        checked: bt.on
                        onToggled: if (bt.adapter) bt.adapter.enabled = !bt.adapter.enabled
                    }
                    Sep {}
                    Repeater {
                        model: bt.on ? bt.devs : []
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
                               : d.connected ? (d.batteryAvailable ? "󰥉 " + Math.round(d.battery * 100) + "%" : Tr.t("Conectado"))
                               : d.paired ? Tr.t("Emparejado") : Tr.t("Nuevo")
                            onClicked: {
                                if (d.connected) d.disconnect();
                                else if (d.paired) d.connect();
                                else { d.trusted = true; d.pair(); }
                            }
                        }
                    }
                    Hint { visible: bt.on && bt.devs.length === 0; text: Tr.t("Buscando dispositivos…") }
                }

                // ════════ Sonido ════════
                ColumnLayout {
                    id: snd
                    visible: page.section === "sound"
                    Layout.fillWidth: true
                    spacing: 8
                    readonly property var sink: Pipewire.defaultAudioSink
                    readonly property var source: Pipewire.defaultAudioSource

                    function nodeName(n) {
                        if (!n) return "";
                        const id = n.name || "";
                        if (id.indexOf("max98927") >= 0 || id.indexOf("max98357") >= 0 || id.indexOf("rt1015") >= 0) return Tr.t("Altavoces");
                        if (id.indexOf("da7219") >= 0) return Tr.t("Auriculares / micrófono (jack)");
                        if (id.indexOf("hdaudio") >= 0 || id.indexOf("hdmi") >= 0) return "HDMI / DisplayPort";
                        if (id.indexOf("dmic") >= 0) return Tr.t("Micrófono interno");
                        return n.description || n.nickname || id;
                    }

                    Slider {
                        text: Tr.t("Volumen")
                        readonly property var a: snd.sink && snd.sink.audio ? snd.sink.audio : null
                        value: a ? a.volume : 0
                        shown: a && a.muted ? Tr.t("Silenciado") : Math.round(value * 100) + " %"
                        icon: muted ? "󰝟" : value > 0.5 ? "󰕾" : value > 0 ? "󰖀" : "󰕿"
                        muted: !a || a.muted
                        onMoved: v => { if (a) { a.volume = v; if (a.muted && v > 0) a.muted = false; } }
                        onIconClicked: if (a) a.muted = !a.muted
                    }
                    Slider {
                        visible: snd.source !== null
                        text: Tr.t("Micrófono")
                        readonly property var a: snd.source && snd.source.audio ? snd.source.audio : null
                        value: a ? a.volume : 0
                        shown: a && a.muted ? Tr.t("Silenciado") : Math.round(value * 100) + " %"
                        icon: muted ? "󰍭" : "󰍬"
                        muted: !a || a.muted
                        onMoved: v => { if (a) { a.volume = v; if (a.muted && v > 0) a.muted = false; } }
                        onIconClicked: if (a) a.muted = !a.muted
                    }

                    Heading { text: Tr.t("Salida") }
                    Repeater {
                        model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
                        delegate: ListRow {
                            required property var modelData
                            icon: "󰓃"
                            text: snd.nodeName(modelData)
                            active: Pipewire.defaultAudioSink === modelData
                            onClicked: Pipewire.preferredDefaultAudioSink = modelData
                        }
                    }
                    Heading { text: Tr.t("Entrada") }
                    Repeater {
                        model: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
                        delegate: ListRow {
                            required property var modelData
                            icon: "󰍬"
                            text: snd.nodeName(modelData)
                            active: Pipewire.defaultAudioSource === modelData
                            onClicked: Pipewire.preferredDefaultAudioSource = modelData
                        }
                    }
                }

                // ════════ Pantalla ════════
                ColumnLayout {
                    id: disp
                    visible: page.section === "display"
                    Layout.fillWidth: true
                    spacing: 10
                    property real bright: -1        // 0..1, -1 = sin control de brillo
                    property var outputs: []

                    readonly property bool wantInfo: visible && page.active
                    onWantInfoChanged: if (wantInfo) { brightGet.running = true; outGet.running = true; }

                    Process {
                        id: brightGet
                        command: ["sh", "-c", "brightnessctl -m -c backlight 2>/dev/null | head -1"]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const f = text.trim().split(",");
                                disp.bright = f.length >= 5 ? Number(f[2]) / Number(f[4]) : -1;
                            }
                        }
                    }
                    Process {
                        id: outGet
                        command: ["niri", "msg", "--json", "outputs"]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                try {
                                    const o = JSON.parse(text);
                                    disp.outputs = Object.values(o).sort((a, b) => a.name.localeCompare(b.name));
                                } catch (e) { disp.outputs = []; }
                            }
                        }
                    }
                    Timer {
                        id: brightSet
                        interval: 60
                        property real v: 0
                        onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.max(1, Math.round(v * 100)) + "%"])
                    }

                    Slider {
                        visible: disp.bright >= 0
                        text: Tr.t("Brillo")
                        icon: "󰃠"
                        value: disp.bright
                        shown: Math.round(value * 100) + " %"
                        onMoved: v => { disp.bright = Math.max(0.01, v); brightSet.v = disp.bright; brightSet.restart(); }
                    }

                    Repeater {
                        model: disp.outputs
                        delegate: ColumnLayout {
                            id: outItem
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 6
                            readonly property bool isOn: !!modelData.logical
                            readonly property real scale: Settings.s.scales[modelData.name] || (isOn ? modelData.logical.scale : 1)
                            readonly property var modeOptions: {
                                const seen = {}, out = [];
                                const ms = (modelData.modes || []).slice().sort((a, b) =>
                                    (b.width * b.height - a.width * a.height) || (b.refresh_rate - a.refresh_rate));
                                for (const m of ms) {
                                    const hz = Math.round(m.refresh_rate / 1000);
                                    const k = m.width + "x" + m.height + "@" + hz;
                                    if (seen[k] || out.length >= 8) continue;
                                    seen[k] = true;
                                    out.push({ label: m.width + "×" + m.height + " · " + hz + " Hz",
                                               value: m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(3) });
                                }
                                return out;
                            }
                            readonly property string modeNow: mode ? mode.width + "x" + mode.height + "@" + (mode.refresh_rate / 1000).toFixed(3) : ""
                            readonly property var mode: modelData.modes[modelData.current_mode] || null
                            Heading {
                                text: (outItem.modelData.make + " " + outItem.modelData.model).trim()
                                      + " · " + outItem.modelData.name
                            }
                            Hint {
                                text: outItem.mode
                                    ? Tr.t("%1×%2 a %3 Hz").arg(outItem.mode.width).arg(outItem.mode.height).arg(Math.round(outItem.mode.refresh_rate / 1000))
                                    : ""
                            }
                            Toggle {
                                visible: disp.outputs.length > 1
                                         && (!outItem.isOn || disp.outputs.filter(x => x.logical).length > 1)
                                text: Tr.t("Usar esta pantalla")
                                checked: outItem.isOn
                                onToggled: { Settings.setOutput("outputsOff", outItem.modelData.name, outItem.isOn ? true : null); outRefresh.restart(); }
                            }
                            Label { visible: outItem.isOn && outItem.modeOptions.length > 1; text: Tr.t("Resolución") }
                            Choice {
                                visible: outItem.isOn && outItem.modeOptions.length > 1
                                options: outItem.modeOptions
                                current: Settings.s.modes[outItem.modelData.name] || outItem.modeNow
                                onPicked: v => { Settings.setOutput("modes", outItem.modelData.name, v); outRefresh.restart(); }
                            }
                            Label { visible: outItem.isOn; text: Tr.t("Orientación") }
                            Choice {
                                visible: outItem.isOn
                                options: [
                                    { label: Tr.t("Normal"), value: "normal" }, { label: "90°", value: "90" },
                                    { label: "180°", value: "180" }, { label: "270°", value: "270" }
                                ]
                                current: Settings.s.transforms[outItem.modelData.name] || "normal"
                                onPicked: v => { Settings.setOutput("transforms", outItem.modelData.name, v === "normal" ? null : v); outRefresh.restart(); }
                            }
                            Label { visible: outItem.isOn; text: Tr.t("Tamaño de textos y ventanas") }
                            Choice {
                                visible: outItem.isOn
                                options: [
                                    { label: "100 %", value: 1 }, { label: "125 %", value: 1.25 },
                                    { label: "150 %", value: 1.5 }, { label: "175 %", value: 1.75 },
                                    { label: "200 %", value: 2 }
                                ]
                                current: outItem.scale
                                onPicked: v => {
                                    const sc = Object.assign({}, Settings.s.scales);
                                    sc[outItem.modelData.name] = v;
                                    Settings.s.scales = sc;
                                    Settings.changed();
                                    outRefresh.restart();
                                }
                            }
                        }
                    }
                    Timer { id: outRefresh; interval: 800; onTriggered: outGet.running = true }

                    Heading { text: Tr.t("Luz nocturna") }
                    Choice {
                        options: [
                            { label: Tr.t("Desactivada"), value: "off" },
                            { label: Tr.t("De 20:00 a 7:00"), value: "auto" },
                            { label: Tr.t("Siempre"), value: "on" }
                        ]
                        current: Settings.s.nightMode
                        onPicked: v => Settings.setNight(v)
                    }
                    Slider {
                        visible: Settings.s.nightMode !== "off"
                        text: Tr.t("Calidez")
                        from: 2500; to: 5500
                        value: 8000 - Settings.s.nightTemp
                        shown: Settings.s.nightTemp + " K"
                        onMoved: v => { Settings.s.nightTemp = Math.round((8000 - v) / 100) * 100; Settings.save(); }
                    }
                    Hint {
                        text: Settings.nightAvailable
                            ? Tr.t("Quita luz azul de la pantalla para cansar menos la vista por la noche.")
                            : Tr.t("Falta wlsunset: reconstruye el sistema (sudo nixos-rebuild switch) para usar la luz nocturna.")
                        color: Settings.nightAvailable ? Theme.dim : Theme.red
                    }

                    Heading { text: Tr.t("Apagar la pantalla si no se usa") }
                    Choice {
                        options: [
                            { label: "5 min", value: 5 }, { label: "10 min", value: 10 },
                            { label: "15 min", value: 15 }, { label: "30 min", value: 30 },
                            { label: Tr.t("Nunca"), value: 0 }
                        ]
                        current: Settings.s.idleMinutes
                        onPicked: v => Settings.setIdle(v)
                    }
                    Hint { text: Tr.t("Pasado ese tiempo sale el salvapantallas; 5 minutos después se bloquea (pide tu contraseña) y a los 10 se apaga la pantalla. Al suspender o cerrar la tapa se bloquea siempre, también con «Nunca».") }
                }

                // ════════ Apariencia ════════
                ColumnLayout {
                    id: look
                    visible: page.section === "look"
                    Layout.fillWidth: true
                    spacing: 10
                    // Recargar al entrar en la sección o al abrir el panel ya en ella
                    readonly property bool wantWalls: visible && page.active
                    onWantWallsChanged: if (wantWalls) Wallpapers.refresh()

                    Heading { text: Tr.t("Fondo de pantalla") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: Wallpapers.all
                            delegate: Rectangle {
                                id: wall
                                required property var modelData
                                readonly property bool on: Wallpapers.isCurrent(modelData.path)
                                width: 128; height: 72; radius: 8
                                color: Theme.surface
                                border.width: on ? 2 : 1
                                border.color: on ? Theme.nix : wallMa.containsMouse ? Theme.dim : Theme.line
                                ClippingRectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: 6
                                    color: "transparent"
                                    Image {
                                        anchors.fill: parent
                                        source: wall.modelData.video ? (wall.modelData.thumb !== "" ? "file://" + wall.modelData.thumb : "")
                                                                     : "file://" + wall.modelData.path
                                        sourceSize.width: 256
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                    Rectangle {
                                        visible: wall.modelData.video
                                        anchors { left: parent.left; bottom: parent.bottom; margins: 4 }
                                        width: 20; height: 20; radius: 10
                                        color: "#cc0a0a0a"
                                        Label { anchors.centerIn: parent; text: "󰐊"; color: Theme.nix; font.pixelSize: 11 }
                                    }
                                }
                                MouseArea {
                                    id: wallMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Wallpapers.set(wall.modelData.path)
                                }
                            }
                        }
                    }
                    Hint { text: Tr.t("Para añadir más fondos, copia imágenes en %1 y vídeos o GIF (fondos animados) en %2. También puedes cambiarlo con el botón junto al reloj.").arg(Wallpapers.short(Wallpapers.picturesDir)).arg(Wallpapers.short(Wallpapers.videosDir)) }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Button { text: Tr.t("Elegir otra imagen o vídeo…"); onClicked: pickWall.running = true }
                        Button { text: Tr.t("Abrir carpeta de fondos"); onClicked: { Ui.launcherOpen = false; Quickshell.execDetached(["dolphin", Wallpapers.picturesDir]); } }
                    }
                    Process {
                        id: pickWall
                        command: ["kdialog", "--title", Tr.t("Elegir fondo de pantalla"), "--getopenfilename", Quickshell.env("HOME"),
                                  "image/png image/jpeg image/webp image/gif video/mp4 video/webm video/x-matroska video/quicktime"]
                        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f !== "") Settings.setWallpaper(f); } }
                    }

                    Heading { text: Tr.t("Color de acento") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: Object.keys(Theme.accents)
                            delegate: Rectangle {
                                id: sw
                                required property string modelData
                                readonly property var a: Theme.accents[modelData]
                                readonly property bool on: (Settings.s.accent || "nix") === modelData
                                width: 34; height: 34; radius: 17
                                color: a.light
                                border.width: on ? 3 : 0
                                border.color: Theme.fg
                                Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: sw.a.dark; visible: sw.on }
                                MouseArea {
                                    id: swMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { Settings.s.accent = sw.modelData; Settings.changed(); }
                                }
                            }
                        }
                    }
                    Hint { text: Tr.t("%1 · se usa en la barra, el dock, los menús y las pestañas de niri.").arg(Tr.t(Theme.accent.name)) }

                    Heading { text: Tr.t("Tamaño") }
                    Label { text: Tr.t("Texto de la barra y los menús") }
                    Choice {
                        options: [
                            { label: Tr.t("Pequeño"), value: 0.9 }, { label: Tr.t("Normal"), value: 1 },
                            { label: Tr.t("Grande"), value: 1.2 }, { label: Tr.t("Muy grande"), value: 1.4 }
                        ]
                        current: Settings.s.textScale
                        onPicked: v => { Settings.s.textScale = v; Settings.save(); }
                    }
                    Slider {
                        text: Tr.t("Tamaño del dock")
                        from: 40; to: 80
                        value: Settings.s.dockSize
                        shown: Math.round(value) + " px"
                        onMoved: v => { Settings.s.dockSize = Math.round(v); Settings.save(); }
                    }

                    Heading { text: Tr.t("Ventanas") }
                    Slider {
                        text: Tr.t("Separación entre ventanas")
                        from: 0; to: 40
                        value: Settings.s.gaps
                        shown: Math.round(value) + " px"
                        onMoved: v => { Settings.s.gaps = Math.round(v); Settings.changed(); }
                    }
                    Slider {
                        text: Tr.t("Esquinas redondeadas")
                        from: 0; to: 24
                        value: Settings.s.radius
                        shown: Math.round(value) + " px"
                        onMoved: v => { Settings.s.radius = Math.round(v); Settings.changed(); }
                    }
                    Slider {
                        text: Tr.t("Transparencia de las ventanas sin foco")
                        from: 0; to: 0.5
                        value: 1 - Settings.s.inactiveOpacity
                        shown: Math.round(value * 100) + " %"
                        onMoved: v => { Settings.s.inactiveOpacity = Math.round((1 - v) * 100) / 100; Settings.changed(); }
                    }
                    Toggle {
                        text: Tr.t("Sombras")
                        checked: Settings.s.shadows
                        onToggled: { Settings.s.shadows = !Settings.s.shadows; Settings.changed(); }
                    }
                    Toggle {
                        text: Tr.t("Animaciones")
                        sub: Tr.t("Desactívalas si el equipo va lento")
                        checked: Settings.s.animations
                        onToggled: { Settings.s.animations = !Settings.s.animations; Settings.changed(); }
                    }
                }

                // ════════ Dock e inicio ════════
                ColumnLayout {
                    id: dockSec
                    visible: page.section === "dock"
                    Layout.fillWidth: true
                    spacing: 6

                    Heading { text: Tr.t("Apps fijadas en el dock") }
                    Repeater {
                        model: Settings.s.pinned || []
                        delegate: AppRow {
                            required property string modelData
                            required property int index
                            appId: modelData
                            IconBtn { icon: "\u{F0141}"; visible: index > 0; onClicked: Settings.movePin(modelData, -1) }
                            IconBtn { icon: "\u{F0142}"; visible: index < Settings.s.pinned.length - 1; onClicked: Settings.movePin(modelData, 1) }
                            IconBtn { icon: "\u{F0156}"; onClicked: Settings.togglePin(modelData) }
                        }
                    }
                    Hint { visible: (Settings.s.pinned || []).length === 0; text: Tr.t("No hay ninguna app fijada.") }

                    Heading { text: Tr.t("Abrir al iniciar sesión") }
                    Repeater {
                        model: Settings.s.autostart || []
                        delegate: AppRow {
                            required property string modelData
                            appId: modelData
                            IconBtn { icon: "\u{F0156}"; onClicked: Settings.toggleAutostart(modelData) }
                        }
                    }
                    Hint { visible: (Settings.s.autostart || []).length === 0; text: Tr.t("Ninguna: al entrar solo sale el escritorio.") }

                    Heading { text: Tr.t("Añadir apps") }
                    SearchField { id: dockSearch; placeholder: Tr.t("Buscar app…") }
                    Repeater {
                        model: {
                            const q = dockSearch.text.trim().toLowerCase();
                            if (q === "") return [];
                            return DesktopEntries.applications.values
                                .filter(e => !e.noDisplay && (e.name.toLowerCase().indexOf(q) >= 0 || e.id.toLowerCase().indexOf(q) >= 0))
                                .slice(0, 8).map(e => e.id);
                        }
                        delegate: AppRow {
                            required property string modelData
                            appId: modelData
                            Button {
                                text: Settings.isPinned(modelData) ? Tr.t("Quitar del dock") : Tr.t("Fijar en el dock")
                                onClicked: Settings.togglePin(modelData)
                            }
                            Button {
                                text: Settings.isAutostart(modelData) ? Tr.t("No abrir al iniciar") : Tr.t("Abrir al iniciar")
                                onClicked: Settings.toggleAutostart(modelData)
                            }
                        }
                    }
                    Hint { text: Tr.t("También con clic derecho sobre una app en el dock o en el menú de inicio. Que el dock se oculte o no, en «Barra y reloj».") }
                }

                // ════════ Ratón y teclado ════════
                ColumnLayout {
                    id: inp
                    visible: page.section === "input"
                    Layout.fillWidth: true
                    spacing: 10

                    readonly property var layouts: [
                        { label: Tr.t("Español"), value: "es:" },
                        { label: Tr.t("Español (catalán)"), value: "es:cat" },
                        { label: Tr.t("Inglés (EE. UU.)"), value: "us:" },
                        { label: Tr.t("Inglés internacional"), value: "us:intl" },
                        { label: Tr.t("Francés"), value: "fr:" },
                        { label: Tr.t("Alemán"), value: "de:" },
                        { label: Tr.t("Portugués"), value: "pt:" }
                    ]

                    Heading { text: "Touchpad" }
                    Slider {
                        text: Tr.t("Velocidad del puntero")
                        from: -1; to: 1
                        value: Settings.s.touchpadSpeed
                        shown: value > 0.05 ? Tr.t("Rápida") : value < -0.05 ? Tr.t("Lenta") : Tr.t("Normal")
                        onMoved: v => { Settings.s.touchpadSpeed = Math.round(v * 20) / 20; Settings.changed(); }
                    }
                    Toggle {
                        text: Tr.t("Tocar para hacer clic")
                        checked: Settings.s.tap
                        onToggled: { Settings.s.tap = !Settings.s.tap; Settings.changed(); }
                    }
                    Toggle {
                        text: Tr.t("Desplazamiento natural")
                        sub: Tr.t("El contenido sigue a los dedos, como en el móvil")
                        checked: Settings.s.naturalScroll
                        onToggled: { Settings.s.naturalScroll = !Settings.s.naturalScroll; Settings.changed(); }
                    }
                    Toggle {
                        text: Tr.t("Desactivar mientras escribes")
                        checked: Settings.s.dwt
                        onToggled: { Settings.s.dwt = !Settings.s.dwt; Settings.changed(); }
                    }

                    Heading { text: Tr.t("Ratón") }
                    Slider {
                        text: Tr.t("Velocidad del puntero")
                        from: -1; to: 1
                        value: Settings.s.mouseSpeed
                        shown: value > 0.05 ? Tr.t("Rápida") : value < -0.05 ? Tr.t("Lenta") : Tr.t("Normal")
                        onMoved: v => { Settings.s.mouseSpeed = Math.round(v * 20) / 20; Settings.changed(); }
                    }
                    Toggle {
                        text: Tr.t("Desplazamiento natural")
                        checked: Settings.s.mouseNatural
                        onToggled: { Settings.s.mouseNatural = !Settings.s.mouseNatural; Settings.changed(); }
                    }

                    Heading { text: Tr.t("Teclado") }
                    Label { text: Tr.t("Distribución") }
                    Choice {
                        options: inp.layouts
                        current: Settings.s.kbLayout + ":" + Settings.s.kbVariant
                        onPicked: v => {
                            const p = String(v).split(":");
                            Settings.s.kbLayout = p[0];
                            Settings.s.kbVariant = p[1] || "";
                            Settings.changed();
                        }
                    }
                    Toggle {
                        text: Tr.t("Bloq Num activado al iniciar")
                        checked: Settings.s.numlock
                        onToggled: { Settings.s.numlock = !Settings.s.numlock; Settings.changed(); }
                    }
                }

                // ════════ Notificaciones ════════
                ColumnLayout {
                    id: notif
                    visible: page.section === "notif"
                    Layout.fillWidth: true
                    spacing: 8
                    property var history: []

                    readonly property bool want: visible && page.active
                    onWantChanged: if (want) histProc.running = true
                    Process {
                        id: histProc
                        command: ["makoctl", "history", "-j"]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                try { notif.history = JSON.parse(text).slice(0, 12); } catch (e) { notif.history = []; }
                            }
                        }
                    }
                    Timer { id: histRefresh; interval: 600; onTriggered: histProc.running = true }

                    Toggle {
                        text: Tr.t("No molestar")
                        sub: Tr.t("No aparecen avisos (los urgentes sí). Se guardan en el historial.")
                        checked: Ui.dnd
                        onToggled: Ui.setDnd(!Ui.dnd)
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Button { text: Tr.t("Mostrar la última otra vez"); onClicked: { Quickshell.execDetached(["makoctl", "restore"]); histRefresh.restart(); } }
                        Button { text: Tr.t("Cerrar todas"); onClicked: { Quickshell.execDetached(["makoctl", "dismiss", "-a"]); histRefresh.restart(); } }
                    }

                    Heading { text: Tr.t("Recientes") }
                    Repeater {
                        model: notif.history
                        delegate: RowLayout {
                            id: nrow
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 10
                            Rectangle {
                                Layout.alignment: Qt.AlignTop
                                Layout.topMargin: 2
                                implicitWidth: 28; implicitHeight: 28; radius: 8
                                color: Theme.surface
                                Label {
                                    anchors.centerIn: parent
                                    text: (nrow.modelData.app_name || "?").charAt(0).toUpperCase()
                                    color: nrow.modelData.urgency === "critical" ? Theme.red : Theme.nix
                                    font.bold: true
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                RowLayout {
                                    Layout.fillWidth: true
                                    Label { text: nrow.modelData.summary || ""; Layout.fillWidth: true; elide: Text.ElideRight; font.bold: true }
                                    Label { text: nrow.modelData.app_name || ""; color: Theme.faint; font.pixelSize: Theme.fontSize }
                                }
                                Hint {
                                    visible: text !== ""
                                    text: (nrow.modelData.body || "").replace(/<[^>]*>/g, "")
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                    Hint { visible: notif.history.length === 0; text: Tr.t("No hay notificaciones recientes.") }
                }

                // ════════ Barra y reloj ════════
                ColumnLayout {
                    visible: page.section === "bar"
                    Layout.fillWidth: true
                    spacing: 10

                    // Vista previa del reloj
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 56
                        radius: 10
                        color: Theme.surface
                        border.color: Theme.line
                        SystemClock { id: prevClock; precision: SystemClock.Seconds }
                        Label {
                            anchors.centerIn: parent
                            font.pixelSize: Theme.fontSize + 6
                            font.bold: true
                            text: Qt.locale(Tr.lang === "es" ? "es_ES" : "en_US").toString(prevClock.date,
                                (Settings.s.clockDate ? "ddd d MMM  " : "")
                                + (Settings.s.clock24 ? "HH:mm" : "h:mm") + (Settings.s.clockSeconds ? ":ss" : "")
                                + (Settings.s.clock24 ? "" : " AP"))
                        }
                    }

                    Heading { text: Tr.t("Reloj") }
                    Toggle {
                        text: Tr.t("Formato de 24 horas")
                        checked: Settings.s.clock24
                        onToggled: { Settings.s.clock24 = !Settings.s.clock24; Settings.save(); }
                    }
                    Toggle {
                        text: Tr.t("Mostrar los segundos")
                        checked: Settings.s.clockSeconds
                        onToggled: { Settings.s.clockSeconds = !Settings.s.clockSeconds; Settings.save(); }
                    }
                    Toggle {
                        text: Tr.t("Mostrar la fecha")
                        checked: Settings.s.clockDate
                        onToggled: { Settings.s.clockDate = !Settings.s.clockDate; Settings.save(); }
                    }

                    Heading { text: Tr.t("Distribución") }
                    Choice {
                        options: [
                            { label: Tr.t("Barra arriba, dock abajo"), value: "top/bottom" },
                            { label: Tr.t("Barra arriba, dock a la izquierda"), value: "top/left" },
                            { label: Tr.t("Barra arriba, dock a la derecha"), value: "top/right" },
                            { label: Tr.t("Barra abajo, dock a la izquierda"), value: "bottom/left" },
                            { label: Tr.t("Barra abajo, dock arriba"), value: "bottom/top" },
                            { label: Tr.t("Todo junto abajo (escritorio estándar)"), value: "bottom/bar" },
                            { label: Tr.t("Todo junto arriba"), value: "top/bar" }
                        ]
                        current: Ui.barPos + "/" + Ui.dockPos
                        onPicked: v => {
                            const p = String(v).split("/");
                            Settings.s.barPos = p[0];
                            Settings.s.dockPos = p[1];
                            Settings.save();
                        }
                    }
                    Toggle {
                        visible: !Ui.merged
                        text: Tr.t("Ocultar el dock automáticamente")
                        sub: Tr.t("Se esconde cuando hay ventanas y aparece al llevar el ratón a su borde. Desactivado, se queda siempre a la vista y las ventanas le dejan sitio.")
                        checked: Settings.s.dockAutoHide
                        onToggled: { Settings.s.dockAutoHide = !Settings.s.dockAutoHide; Settings.save(); }
                    }

                    Heading { text: Tr.t("Barra") }
                    Toggle {
                        text: Tr.t("Mostrar CPU, RAM y disco")
                        sub: Tr.t("Cada uno abre un desplegable con gráficas y lo que más gasta")
                        checked: Settings.s.barStats
                        onToggled: { Settings.s.barStats = !Settings.s.barStats; Settings.save(); }
                    }
                }

                // ════════ Energía ════════
                ColumnLayout {
                    id: pwr
                    visible: page.section === "power"
                    Layout.fillWidth: true
                    spacing: 10
                    readonly property var bat: UPower.displayDevice

                    RowLayout {
                        visible: pwr.bat && pwr.bat.isLaptopBattery
                        Layout.fillWidth: true
                        spacing: 12
                        Label {
                            text: pwr.bat && pwr.bat.state === UPowerDeviceState.Charging ? "󰂄" : "󰁹"
                            color: Theme.nix
                            font.pixelSize: 28
                        }
                        ColumnLayout {
                            spacing: 1
                            Label { text: pwr.bat ? Math.round(pwr.bat.percentage * 100) + " %" : ""; font.pixelSize: Theme.fontSize + 6; font.bold: true }
                            Hint {
                                text: {
                                    const b = pwr.bat;
                                    if (!b) return "";
                                    const fmt = s => { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h > 0 ? h + " h " + m + " min" : m + " min"; };
                                    if (b.state === UPowerDeviceState.Charging) return b.timeToFull > 0 ? Tr.t("Cargando · llena en %1").arg(fmt(b.timeToFull)) : Tr.t("Cargando");
                                    if (b.state === UPowerDeviceState.FullyCharged) return Tr.t("Cargada");
                                    return b.timeToEmpty > 0 ? Tr.t("Quedan %1").arg(fmt(b.timeToEmpty)) : Tr.t("Con batería");
                                }
                            }
                        }
                    }

                    Heading { text: Tr.t("Modo de energía") }
                    Choice {
                        options: {
                            const o = [{ label: Tr.t("Ahorro"), value: PowerProfile.PowerSaver },
                                       { label: Tr.t("Equilibrado"), value: PowerProfile.Balanced }];
                            if (PowerProfiles.hasPerformanceProfile) o.push({ label: Tr.t("Rendimiento"), value: PowerProfile.Performance });
                            return o;
                        }
                        current: PowerProfiles.profile
                        onPicked: v => PowerProfiles.profile = v
                    }
                    Hint { text: Tr.t("Ahorro alarga la batería; Rendimiento da más potencia y gasta más.") }
                }

                // ════════ Programas ════════
                ColumnLayout {
                    id: apps
                    visible: page.section === "apps"
                    Layout.fillWidth: true
                    spacing: 8

                    property var all: []          // filas de mono-apps.sh list
                    property var pending: []      // quitados de la configuración, falta aplicar
                    property bool loading: false
                    property string filter: "apps"   // "apps" (con icono en el menú) o "all"
                    property string sort: "size"
                    property string open: ""         // fila desplegada (ruta del paquete)
                    property string message: ""
                    property string confirm: ""      // fila a la que se le ha pulsado "Quitar" una vez

                    readonly property var shown: {
                        const q = search.text.trim().toLowerCase();
                        let l = all.filter(a => (filter === "all" || a.desktop !== "" || a.kind === "flatpak")
                                             && (q === "" || a.name.toLowerCase().indexOf(q) >= 0 || a.pname.toLowerCase().indexOf(q) >= 0));
                        if (sort === "size") l.sort((a, b) => b.uniq - a.uniq);
                        else l.sort((a, b) => a.name.localeCompare(b.name));
                        return l;
                    }
                    readonly property real maxSize: all.reduce((m, a) => Math.max(m, a.uniq), 1)

                    readonly property bool want: visible && page.active
                    onWantChanged: if (want) reload()
                    function reload() {
                        if (!listProc.running) { loading = true; listProc.running = true; }
                        pendProc.running = true;
                    }

                    // tipo  ruta  paquete  nombre  icono  propio  liberaría  quitable  escritorio
                    Process {
                        id: listProc
                        command: ["sh", page.appsScript, "list"]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                apps.all = text.split("\n").filter(l => l.indexOf("\t") > 0).map(l => {
                                    const f = l.split("\t");
                                    return { kind: f[0], path: f[1], pname: f[2], name: f[3], icon: f[4],
                                             own: Number(f[5]), uniq: Number(f[6]), rem: f[7] || "", desktop: f[8] || "" };
                                });
                                apps.loading = false;
                            }
                        }
                    }
                    Process {
                        id: pendProc
                        command: ["sh", page.appsScript, "pending"]
                        stdout: StdioCollector { onStreamFinished: apps.pending = text.split("\n").filter(x => x !== "") }
                    }
                    Process {
                        id: actProc
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const t = text.trim();
                                apps.message = t.startsWith("ERROR") ? t.replace(/^ERROR\s*/, "") : "";
                                apps.confirm = "";
                                apps.reload();
                            }
                        }
                    }
                    function run(args) { actProc.command = ["sh", page.appsScript].concat(args); actProc.running = true; }

                    // Dónde está y si se puede quitar
                    function info(a) {
                        if (a.kind === "flatpak") return { can: true, where: Tr.t("Instalado con Flatpak") };
                        if (a.kind === "profile") return { can: true, where: Tr.t("Instalado con nix profile") };
                        if (a.rem === "system") return { can: false, where: Tr.t("Es parte del escritorio Mono Nix (niri, barra, ajustes…)") };
                        if (a.rem === "multi") return { can: false, where: Tr.t("Aparece en varias listas de la configuración: quítalo a mano") };
                        if (a.rem === "") return { can: false, where: Tr.t("Viene con el sistema (NixOS o KDE Plasma)") };
                        const m = a.rem.match(/^(.*):(\d+):([^:]+)$/);
                        const file = m[1].replace(/^.*\/(modules|home|hosts)\//, "$1/");
                        return { can: true, file: m[1], line: m[2], token: m[3],
                                 where: Tr.t("En tu configuración: %1, línea %2").arg(file).arg(m[2]) };
                    }
                    function isPending(a) {
                        const i = info(a);
                        return i.token !== undefined && pending.indexOf(i.token) >= 0;
                    }
                    function remove(a) {
                        const i = info(a);
                        if (a.kind === "flatpak") run(["flatpak-remove", a.path, a.rem || "system"]);
                        else if (a.kind === "profile") run(["profile-remove", a.path]);
                        else run(["remove", i.file, i.line, i.token]);
                    }

                    Hint { text: Tr.t("Todo lo instalado en este equipo y cuánto espacio liberarías al quitarlo. Lo que está en tu configuración se quita del archivo .nix y se aplica al pulsar «Aplicar cambios».") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Button {
                            text: "󰏗  " + Tr.t("Instalar programas")
                            onClicked: { Ui.launcherOpen = false; Quickshell.execDetached(["plasma-discover", "--mode", "Browsing"]); }
                        }
                        Button {
                            text: Tr.t("Actualizar el sistema")
                            onClicked: Jobs.start("update")
                        }
                    }
                    Hint { text: Tr.t("«Instalar programas» abre Discover: apps de Flathub que se instalan al momento, sin contraseña ni reconstruir. Luego aparecen en el menú y se quitan desde aquí.") }

                    // Cambios pendientes
                    Rectangle {
                        visible: apps.pending.length > 0
                        Layout.fillWidth: true
                        implicitHeight: pendCol.implicitHeight + 20
                        radius: 10
                        color: "#14" + String(Theme.nix).slice(1)
                        border.color: Theme.nixDark
                        ColumnLayout {
                            id: pendCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                            spacing: 8
                            Label {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: Tr.t("Para quitar: %1").arg(apps.pending.join(", "))
                            }
                            Hint { text: Tr.t("Te pedirá la contraseña y tarda un poco; puedes seguir usando el equipo mientras.") }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 8
                                Button {
                                    text: Tr.t("Aplicar cambios")
                                    onClicked: Jobs.start("apply")
                                }
                                Button { text: Tr.t("Deshacer el último"); onClicked: apps.run(["undo"]) }
                            }
                        }
                    }
                    JobCard { kinds: ["apply", "update"] }
                    Connections { target: Jobs; function onFinished() { apps.reload(); } }
                    Hint { visible: apps.message !== ""; text: apps.message; color: Theme.red }

                    SearchField { id: search; placeholder: Tr.t("Buscar programa…") }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Choice {
                            Layout.fillWidth: false
                            options: [{ label: Tr.t("Aplicaciones"), value: "apps" }, { label: Tr.t("Todo"), value: "all" }]
                            current: apps.filter
                            onPicked: v => apps.filter = v
                        }
                        Item { Layout.fillWidth: true }
                        Choice {
                            Layout.fillWidth: false
                            options: [{ label: Tr.t("Por tamaño"), value: "size" }, { label: Tr.t("Por nombre"), value: "name" }]
                            current: apps.sort
                            onPicked: v => apps.sort = v
                        }
                    }
                    Hint {
                        text: apps.loading && apps.all.length === 0
                            ? Tr.t("Calculando tamaños… la primera vez tarda unos segundos.")
                            : Tr.t("%1 programas").arg(apps.shown.length)
                    }

                    Repeater {
                        model: apps.shown
                        delegate: Rectangle {
                            id: appRow
                            required property var modelData
                            readonly property var a: modelData
                            readonly property bool expanded: apps.open === a.path
                            readonly property var inf: apps.info(a)
                            readonly property bool pend: apps.isPending(a)
                            Layout.fillWidth: true
                            implicitHeight: appCol.implicitHeight + 12
                            radius: 8
                            color: expanded ? Theme.surface : appMa.containsMouse ? "#121212" : "transparent"
                            border.color: expanded ? Theme.line : "transparent"

                            MouseArea {
                                id: appMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { apps.open = appRow.expanded ? "" : appRow.a.path; apps.confirm = ""; }
                            }

                            ColumnLayout {
                                id: appCol
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6; leftMargin: 8; rightMargin: 8 }
                                spacing: 6
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Item {
                                        implicitWidth: 24; implicitHeight: 24
                                        IconImage {
                                            id: appIcon
                                            anchors.fill: parent
                                            visible: appRow.a.icon !== ""
                                            asynchronous: true
                                            source: appRow.a.icon === "" ? "" : appRow.a.icon.startsWith("/")
                                                ? "file://" + appRow.a.icon : Quickshell.iconPath(appRow.a.icon, "application-x-executable")
                                        }
                                        Label { anchors.centerIn: parent; visible: appRow.a.icon === ""; text: "󰏗"; color: Theme.dim; font.pixelSize: 18 }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Label {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: appRow.a.name
                                            color: appRow.pend ? Theme.dim : Theme.fg
                                            font.strikeout: appRow.pend
                                        }
                                        SizeBar { Layout.fillWidth: true; frac: appRow.a.uniq / apps.maxSize }
                                    }
                                    Label {
                                        text: appRow.pend ? Tr.t("se quitará") : SysInfo.fmt(appRow.a.uniq)
                                        color: Theme.dim
                                        font.pixelSize: Theme.fontSize + 1
                                        Layout.preferredWidth: 72
                                        horizontalAlignment: Text.AlignRight
                                    }
                                    Label { text: appRow.expanded ? "󰅃" : "󰅀"; color: Theme.faint }
                                }

                                // Desplegable con el detalle
                                ColumnLayout {
                                    visible: appRow.expanded
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 34
                                    spacing: 4
                                    Hint {
                                        text: (appRow.a.kind === "flatpak" ? Tr.t("Ocupa %1").arg(SysInfo.fmt(appRow.a.own))
                                              : Tr.t("Paquete: %1 · Ocupa %2 · Al quitarlo liberarías unos %3")
                                                  .arg(appRow.a.pname).arg(SysInfo.fmt(appRow.a.own)).arg(SysInfo.fmt(appRow.a.uniq)))
                                    }
                                    Hint { text: appRow.inf.where }
                                    Hint {
                                        visible: appRow.a.kind === "nix" && appRow.inf.can && appRow.a.uniq < appRow.a.own * 0.2 && appRow.a.own > 0
                                        text: Tr.t("Comparte casi todo con otros programas: quitarlo libera poco.")
                                    }
                                    Flow {
                                        Layout.fillWidth: true
                                        Layout.topMargin: 2
                                        spacing: 8
                                        Button {
                                            visible: appRow.inf.can && !appRow.pend
                                            text: apps.confirm === appRow.a.path ? Tr.t("¿Seguro? Pulsa otra vez") : Tr.t("Quitar")
                                            onClicked: {
                                                if (apps.confirm === appRow.a.path) apps.remove(appRow.a);
                                                else apps.confirm = appRow.a.path;
                                            }
                                        }
                                        Button {
                                            visible: appRow.a.desktop !== "" && appRow.a.kind !== "flatpak"
                                            text: Tr.t("Abrir")
                                            onClicked: {
                                                const e = DesktopEntries.byId(appRow.a.desktop);
                                                if (e) { Ui.launcherOpen = false; e.execute(); }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ════════ Almacenamiento ════════
                ColumnLayout {
                    id: stor
                    visible: page.section === "storage"
                    Layout.fillWidth: true
                    spacing: 8

                    readonly property string home: Quickshell.env("HOME")
                    property var disks: []
                    property var store: null        // { total, current, gens }
                    property string cwd: home
                    property var entries: []        // [{ size, dir, path, name }]
                    property real cwdTotal: 0
                    property bool scanning: false
                    property var cache: ({})
                    property real trash: 0
                    property bool confirmTrash: false

                    readonly property bool want: visible && page.active
                    onWantChanged: if (want) refresh(false)
                    function refresh(force) {
                        if (force) cache = ({});
                        dfProc.running = true;
                        storeProc.running = true;
                        trashProc.running = true;
                        scan();
                    }
                    function go(path) { cwd = path; scan(); }
                    function scan() {
                        if (cache[cwd]) { entries = cache[cwd].entries; cwdTotal = cache[cwd].total; return; }
                        entries = [];
                        scanning = true;
                        duProc.running = false;
                        duProc.command = ["sh", "-c", `
                            du -axd1 -b -- "$1" 2>/dev/null | sort -rn | head -61 | while IFS="$(printf '\\t')" read -r sz p; do
                                [ -d "$p" ] && t=d || t=f
                                printf '%s\\t%s\\t%s\\n' "$sz" "$t" "$p"
                            done`, "sh", cwd];
                        duProc.running = true;
                    }

                    Process {
                        id: dfProc
                        command: ["sh", "-c", "df -P -x tmpfs -x devtmpfs -x efivarfs -x overlay -x squashfs -x ramfs 2>/dev/null | tail -n +2 | awk '$1 ~ /^\\/dev\\// && !seen[$1]++'"]
                        stdout: StdioCollector {
                            onStreamFinished: stor.disks = text.split("\n").filter(l => l.trim() !== "").map(l => {
                                const f = l.trim().split(/\s+/);
                                return { dev: f[0], size: Number(f[1]) * 1024, used: Number(f[2]) * 1024,
                                         pct: Number(f[4].replace("%", "")), mount: f.slice(5).join(" ") };
                            })
                        }
                    }
                    Process {
                        id: storeProc
                        command: ["sh", page.appsScript, "store"]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const f = text.trim().split(/\s+/).map(Number);
                                stor.store = f.length === 3 ? { total: f[0], current: f[1], gens: f[2] } : null;
                            }
                        }
                    }
                    Process {
                        id: trashProc
                        command: ["sh", "-c", 'du -sb "$HOME/.local/share/Trash/files" 2>/dev/null | cut -f1']
                        stdout: StdioCollector { onStreamFinished: stor.trash = Number(text.trim()) || 0 }
                    }
                    Process {
                        id: duProc
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const rows = text.split("\n").filter(l => l.indexOf("\t") > 0).map(l => {
                                    const f = l.split("\t");
                                    return { size: Number(f[0]), dir: f[1] === "d", path: f[2], name: f[2].split("/").pop() };
                                });
                                const self = rows.find(r => r.path === stor.cwd);
                                const list = rows.filter(r => r.path !== stor.cwd).slice(0, 60);
                                const c = Object.assign({}, stor.cache);
                                c[stor.cwd] = { entries: list, total: self ? self.size : 0 };
                                stor.cache = c;
                                stor.entries = list;
                                stor.cwdTotal = self ? self.size : 0;
                                stor.scanning = false;
                            }
                        }
                    }

                    Repeater {
                        model: stor.disks
                        delegate: DiskMeter {
                            required property var modelData
                            text: (modelData.mount === "/" ? Tr.t("Disco del sistema") : modelData.mount === "/boot" ? Tr.t("Arranque (/boot)") : modelData.mount)
                                  + "  ·  " + modelData.dev.replace("/dev/", "")
                            value: Tr.t("%1 libres de %2").arg(SysInfo.fmt(modelData.size - modelData.used)).arg(SysInfo.fmt(modelData.size))
                            frac: modelData.pct / 100
                        }
                    }

                    // ── Carpetas ──
                    Heading { text: Tr.t("Qué ocupa espacio en tu carpeta") }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Button {
                            text: "󰁝"
                            visible: stor.cwd !== stor.home
                            onClicked: stor.go(stor.cwd.substring(0, stor.cwd.lastIndexOf("/")) || "/")
                        }
                        Label {
                            Layout.fillWidth: true
                            elide: Text.ElideLeft
                            text: "~" + stor.cwd.substring(stor.home.length) + (stor.cwdTotal > 0 ? "  ·  " + SysInfo.fmt(stor.cwdTotal) : "")
                            color: Theme.dim
                        }
                        Button {
                            text: Tr.t("Abrir")
                            onClicked: { Ui.launcherOpen = false; Quickshell.execDetached(["dolphin", stor.cwd]); }
                        }
                        Button { text: "󰑐"; onClicked: stor.refresh(true) }
                    }
                    Hint { visible: stor.scanning; text: Tr.t("Midiendo carpetas…") }
                    Repeater {
                        model: stor.entries
                        delegate: Rectangle {
                            id: ent
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 8
                            color: entMa.containsMouse ? Theme.surface : "transparent"
                            RowLayout {
                                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                spacing: 10
                                Label { text: ent.modelData.dir ? "󰉋" : "󰈔"; color: ent.modelData.dir ? Theme.nix : Theme.dim; font.pixelSize: 16 }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Label { text: ent.modelData.name; Layout.fillWidth: true; elide: Text.ElideMiddle; font.pixelSize: Theme.fontSize + 1 }
                                    SizeBar { Layout.fillWidth: true; frac: ent.modelData.size / Math.max(1, stor.cwdTotal); barColor: ent.modelData.dir ? Theme.nix : Theme.dim }
                                }
                                Label {
                                    text: SysInfo.fmt(ent.modelData.size)
                                    color: Theme.dim
                                    font.pixelSize: Theme.fontSize + 1
                                    Layout.preferredWidth: 72
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                            MouseArea {
                                id: entMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (ent.modelData.dir) stor.go(ent.modelData.path);
                                    else { Ui.launcherOpen = false; Quickshell.execDetached(["dolphin", "--select", ent.modelData.path]); }
                                }
                            }
                        }
                    }
                    Hint { text: Tr.t("Pulsa una carpeta para ver qué hay dentro; un archivo, para verlo en Dolphin (allí puedes borrarlo).") }

                    // ── Papelera y Nix ──
                    Heading { text: Tr.t("Liberar espacio") }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label { text: Tr.t("Papelera") }
                            Hint { text: stor.trash > 0 ? Tr.t("Ocupa %1").arg(SysInfo.fmt(stor.trash)) : Tr.t("Vacía") }
                        }
                        Button {
                            visible: stor.trash > 0
                            text: stor.confirmTrash ? Tr.t("¿Seguro? Pulsa otra vez") : Tr.t("Vaciar")
                            onClicked: {
                                if (!stor.confirmTrash) { stor.confirmTrash = true; return; }
                                stor.confirmTrash = false;
                                Quickshell.execDetached(["ktrash6", "--empty"]);
                                trashRefresh.restart();
                            }
                        }
                        Timer { id: trashRefresh; interval: 1500; onTriggered: { trashProc.running = true; stor.refresh(true); } }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label { text: Tr.t("Versiones antiguas del sistema") }
                            Hint {
                                text: stor.store
                                    ? Tr.t("Nix guarda %1 en total; el sistema actual usa %2. Hay %3 versiones para volver atrás en el arranque.")
                                        .arg(SysInfo.fmt(stor.store.total)).arg(SysInfo.fmt(stor.store.current)).arg(stor.store.gens)
                                    : Tr.t("Calculando…")
                            }
                        }
                        Button {
                            text: Tr.t("Limpiar")
                            onClicked: Jobs.start("gc")
                        }
                    }
                    Hint { text: Tr.t("Limpiar borra las versiones de hace más de 7 días (pide la contraseña). La actual y las recientes se quedan.") }
                    JobCard { kinds: ["gc"] }
                }

                // ════════ Usuarios ════════
                ColumnLayout {
                    id: users
                    visible: page.section === "users"
                    Layout.fillWidth: true
                    spacing: 8

                    readonly property string me: Quickshell.env("USER") || ""
                    property var list: []         // [{ name, full, admin, managed, main, state }]
                    property var pending: []      // ["add ana", "admin ana 1", "remove ana files"]
                    property bool canEdit: false  // el repo es tuyo: puedes añadir y quitar
                    property string open: ""      // usuario desplegado
                    property string mode: ""      // "passwd" o "remove" dentro del desplegado
                    property bool adding: false
                    property string message: ""
                    property bool okMsg: false

                    readonly property bool want: visible && page.active
                    onWantChanged: if (want) reload()
                    function reload() {
                        if (!uList.running) uList.running = true;
                        uPend.running = true;
                        uCan.running = true;
                        Shared.refresh();
                    }
                    function say(t, ok) { message = t; okMsg = ok === true; }

                    // Ejecuta mono-users.sh; `input` (contraseña) va por stdin
                    function run(args, input, okText) {
                        if (uAct.running) return;
                        uAct.input = input || "";
                        uAct.okText = okText || "";
                        uAct.command = ["sh", page.usersScript].concat(args);
                        uAct.running = true;
                    }
                    // "Ana López" → "ana"; "José Mª" → "jose"
                    function suggest(full) {
                        const w = full.trim().toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "")
                                      .replace(/[^a-z0-9 _-]/g, "").split(/\s+/).filter(x => x);
                        let n = (w[0] || "").replace(/^[^a-z_]+/, "");
                        return n.slice(0, 32);
                    }
                    function describe(p) {
                        const f = p.split(" ");
                        if (f[0] === "add") return Tr.t("Crear la cuenta de %1").arg(f[1]);
                        if (f[0] === "admin") return (f[2] === "1" ? Tr.t("Hacer administrador a %1") : Tr.t("Quitar los permisos de administrador a %1")).arg(f[1]);
                        if (f[0] === "remove") return (f[2] === "files" ? Tr.t("Eliminar a %1 y sus archivos") : Tr.t("Eliminar a %1 (sus archivos se quedan en /home/%1)")).arg(f[1]);
                        return p;
                    }

                    Process {
                        id: uList
                        command: ["sh", page.usersScript, "list"]
                        stdout: StdioCollector {
                            onStreamFinished: users.list = text.split("\n").filter(l => l.indexOf("\t") > 0).map(l => {
                                const f = l.split("\t");
                                return { name: f[0], full: f[1], admin: f[2] === "1", managed: f[3] === "1", main: f[4] === "1", state: f[5] };
                            })
                        }
                    }
                    Process {
                        id: uPend
                        command: ["sh", page.usersScript, "pending"]
                        stdout: StdioCollector { onStreamFinished: users.pending = text.split("\n").filter(x => x !== "") }
                    }
                    Process {
                        id: uCan
                        command: ["sh", page.usersScript, "can"]
                        stdout: StdioCollector { onStreamFinished: users.canEdit = text.trim() === "yes" }
                    }
                    Process {
                        id: uAct
                        property string input: ""
                        property string okText: ""
                        stdinEnabled: true
                        onStarted: { write(input + "\n"); input = ""; }
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const t = text.trim();
                                if (t.startsWith("ERROR")) users.say(t.replace(/^ERROR\s*/, ""), false);
                                else { users.say(uAct.okText, true); users.mode = ""; }
                                users.reload();
                            }
                        }
                    }
                    Connections { target: Jobs; function onFinished() { users.reload(); } }

                    Hint { text: Tr.t("Cada persona con su cuenta: sus archivos, su escritorio y sus ajustes. Los administradores pueden instalar, actualizar y cambiar el sistema.") }

                    // Cambios por aplicar
                    Rectangle {
                        visible: users.pending.length > 0
                        Layout.fillWidth: true
                        implicitHeight: uPendCol.implicitHeight + 20
                        radius: 10
                        color: "#14" + String(Theme.nix).slice(1)
                        border.color: Theme.nixDark
                        ColumnLayout {
                            id: uPendCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                            spacing: 6
                            Repeater {
                                model: users.pending
                                delegate: Label {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                    text: "• " + users.describe(modelData)
                                }
                            }
                            Hint { text: Tr.t("Al aplicar se reconstruye el sistema (pide la contraseña y tarda un poco). Hasta entonces las cuentas nuevas no pueden entrar.") }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 8
                                Button { text: Tr.t("Aplicar cambios"); onClicked: Jobs.start("apply") }
                                Button { text: Tr.t("Descartar"); confirm: true; onClicked: users.run(["discard"], "", "") }
                            }
                        }
                    }
                    JobCard { kinds: ["apply"] }
                    Hint { visible: users.message !== ""; text: users.message; color: users.okMsg ? Theme.nix : Theme.red }

                    Repeater {
                        model: users.list
                        delegate: Rectangle {
                            id: uRow
                            required property var modelData
                            readonly property var u: modelData
                            readonly property bool isMe: u.name === users.me
                            readonly property bool expanded: users.open === u.name
                            Layout.fillWidth: true
                            implicitHeight: uCol.implicitHeight + 12
                            radius: 8
                            color: expanded ? Theme.surface : uMa.containsMouse ? "#121212" : "transparent"
                            border.color: expanded ? Theme.line : "transparent"
                            MouseArea {
                                id: uMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { users.open = uRow.expanded ? "" : uRow.u.name; users.mode = ""; users.message = ""; }
                            }
                            ColumnLayout {
                                id: uCol
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6; leftMargin: 8; rightMargin: 8 }
                                spacing: 6
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Rectangle {
                                        implicitWidth: 30; implicitHeight: 30; radius: 15
                                        color: uRow.isMe ? Theme.nixDark : Theme.faint
                                        Label { anchors.centerIn: parent; text: uRow.u.full.charAt(0).toUpperCase(); font.bold: true }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Label {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: uRow.u.full + (uRow.isMe ? "  " + Tr.t("(tú)") : "")
                                            color: uRow.u.state === "remove" ? Theme.dim : Theme.fg
                                            font.strikeout: uRow.u.state === "remove"
                                        }
                                        Hint {
                                            text: uRow.u.name + " · " + (uRow.u.admin ? Tr.t("Administrador") : Tr.t("Usuario estándar"))
                                                + (uRow.u.state === "new" ? " · " + Tr.t("se creará al aplicar") : "")
                                                + (uRow.u.state === "remove" ? " · " + Tr.t("se eliminará al aplicar") : "")
                                        }
                                    }
                                    Label { text: uRow.expanded ? "󰅃" : "󰅀"; color: Theme.faint }
                                }

                                ColumnLayout {
                                    visible: uRow.expanded
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 40
                                    spacing: 6
                                    Hint {
                                        visible: !uRow.u.managed
                                        text: uRow.u.main ? Tr.t("Cuenta principal: la define la configuración del repo.")
                                                          : Tr.t("Esta cuenta no se creó desde aquí: solo puedes cambiarle la contraseña.")
                                    }
                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Button {
                                            visible: uRow.u.state !== "remove"
                                            text: Tr.t("Cambiar contraseña")
                                            onClicked: users.mode = users.mode === "passwd" ? "" : "passwd"
                                        }
                                        Button {
                                            visible: users.canEdit && uRow.u.managed && !uRow.isMe && uRow.u.state !== "remove"
                                            text: uRow.u.admin ? Tr.t("Quitar administrador") : Tr.t("Hacer administrador")
                                            onClicked: users.run(["admin", uRow.u.name, uRow.u.admin ? "0" : "1"], "", Tr.t("Hecho. Pulsa «Aplicar cambios» para que cuente."))
                                        }
                                        Button {
                                            visible: users.canEdit && uRow.u.managed && !uRow.isMe && uRow.u.state !== "remove"
                                            text: Tr.t("Eliminar usuario")
                                            onClicked: users.mode = users.mode === "remove" ? "" : "remove"
                                        }
                                    }
                                    // Contraseña nueva
                                    ColumnLayout {
                                        visible: users.mode === "passwd"
                                        Layout.fillWidth: true
                                        spacing: 6
                                        onVisibleChanged: { pw1.text = ""; pw2.text = ""; }
                                        Field { id: pw1; password: true; placeholder: Tr.t("Contraseña nueva") }
                                        Field { id: pw2; password: true; placeholder: Tr.t("Repítela"); onAccepted: pwSave.clicked() }
                                        RowLayout {
                                            Button {
                                                id: pwSave
                                                text: Tr.t("Guardar")
                                                onClicked: {
                                                    if (pw1.text === "") return users.say(Tr.t("Escribe la contraseña nueva."), false);
                                                    if (pw1.text !== pw2.text) return users.say(Tr.t("Las dos contraseñas no coinciden."), false);
                                                    users.run(["passwd", uRow.u.name], pw1.text, Tr.t("Contraseña cambiada."));
                                                }
                                            }
                                            Hint { text: uRow.u.state === "new" ? Tr.t("Se pondrá al aplicar.") : Tr.t("Pide la contraseña de un administrador.") }
                                        }
                                    }
                                    // Eliminar: con o sin sus archivos
                                    ColumnLayout {
                                        visible: users.mode === "remove"
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Hint { text: Tr.t("Su cuenta desaparece al aplicar. Puedes conservar sus archivos (quedan en /home/%1) o borrarlos para siempre.").arg(uRow.u.name) }
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 8
                                            Button {
                                                text: Tr.t("Eliminar y conservar archivos")
                                                onClicked: users.run(["remove", uRow.u.name, "keep"], "", Tr.t("Pulsa «Aplicar cambios» para terminar."))
                                            }
                                            Button {
                                                text: Tr.t("Eliminar con sus archivos")
                                                confirm: true
                                                onClicked: users.run(["remove", uRow.u.name, "files"], "", Tr.t("Pulsa «Aplicar cambios» para terminar."))
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Añadir
                    Button {
                        visible: users.canEdit && !users.adding
                        text: "󰀔  " + Tr.t("Añadir usuario")
                        onClicked: { users.adding = true; users.message = ""; }
                    }
                    Hint {
                        visible: !users.canEdit
                        text: Tr.t("Para añadir o quitar usuarios entra con la cuenta principal (la dueña de la configuración del sistema).")
                    }
                    Rectangle {
                        visible: users.adding
                        Layout.fillWidth: true
                        implicitHeight: addCol.implicitHeight + 24
                        radius: 10
                        color: Theme.surface
                        border.color: Theme.line
                        onVisibleChanged: if (visible) { addFull.text = ""; addName.text = ""; addPw1.text = ""; addPw2.text = ""; addAdmin.checked = false; addName.touched = false; }
                        ColumnLayout {
                            id: addCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                            spacing: 8
                            Label { text: Tr.t("Nuevo usuario"); font.bold: true }
                            Field {
                                id: addFull
                                placeholder: Tr.t("Nombre completo (p. ej. Ana López)")
                                onTextChanged: if (!addName.touched) addName.text = users.suggest(text)
                            }
                            Field {
                                id: addName
                                property bool touched: false
                                placeholder: Tr.t("Nombre de usuario (para entrar)")
                                onTextChanged: if (text !== users.suggest(addFull.text)) touched = true
                            }
                            Field { id: addPw1; password: true; placeholder: Tr.t("Contraseña") }
                            Field { id: addPw2; password: true; placeholder: Tr.t("Repite la contraseña") }
                            Toggle {
                                id: addAdmin
                                text: Tr.t("Administrador")
                                sub: Tr.t("Podrá instalar programas, actualizar y cambiar el sistema con su contraseña.")
                                checked: false
                                onToggled: checked = !checked
                            }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 8
                                Button {
                                    text: Tr.t("Crear")
                                    onClicked: {
                                        const n = addName.text.trim();
                                        if (addFull.text.trim() === "" || n === "") return users.say(Tr.t("Escribe el nombre completo y el de usuario."), false);
                                        if (!/^[a-z_][a-z0-9_-]{0,31}$/.test(n)) return users.say(Tr.t("El nombre de usuario solo puede llevar minúsculas, números, - y _ (sin espacios ni tildes)."), false);
                                        if (addPw1.text === "") return users.say(Tr.t("Ponle una contraseña."), false);
                                        if (addPw1.text !== addPw2.text) return users.say(Tr.t("Las dos contraseñas no coinciden."), false);
                                        users.run(["add", n, addFull.text.trim(), addAdmin.checked ? "1" : "0"], addPw1.text,
                                                  Tr.t("Usuario añadido. Pulsa «Aplicar cambios» para crearlo."));
                                        users.adding = false;
                                    }
                                }
                                Button { text: Tr.t("Cancelar"); onClicked: users.adding = false }
                            }
                        }
                    }

                    // Programas compartidos
                    Heading { text: Tr.t("Programas compartidos") }
                    Toggle {
                        text: Tr.t("Dejar que los demás usen mis programas")
                        sub: Tr.t("Lo que instales solo para ti (Flatpak de usuario, nix profile, AppImage…) aparece en el lanzador de los demás en «De otros usuarios». Para abrirlo tienen que escribir tu contraseña, y se abre con tu cuenta: con tus archivos y tus ajustes.")
                        checked: Settings.s.shareApps
                        onToggled: { Settings.s.shareApps = !Settings.s.shareApps; Settings.save(); Shared.publish(); }
                    }
                    Hint {
                        text: Shared.apps.length === 0 ? Tr.t("Ahora mismo nadie más comparte programas contigo.")
                            : Tr.t("Compartidos contigo: %1").arg(Shared.apps.map(a => a.name + " (" + a.owner + ")").join(", "))
                    }
                    Hint { text: Tr.t("Lo instalado para todo el sistema (Discover, tu configuración) ya lo pueden usar todos sin contraseña.") }
                }

                // ════════ Sistema ════════
                ColumnLayout {
                    id: about
                    visible: page.section === "about"
                    Layout.fillWidth: true
                    spacing: 6
                    property var info: []
                    property bool copied: false

                    readonly property bool wantInfo: visible && page.active
                    onWantInfoChanged: if (wantInfo) infoGet.running = true
                    Process {
                        id: infoGet
                        command: ["sh", "-c", `
                            echo "Equipo|$(hostname)"
                            echo "Sistema|NixOS $(nixos-version 2>/dev/null | cut -d' ' -f1)"
                            echo "Escritorio|niri $(niri --version 2>/dev/null | cut -d' ' -f2) · Mono Nix"
                            echo "Procesador|$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//;s/(R)//g;s/(TM)//g;s/ CPU.*//')"
                            echo "Memoria|$(free -h --si | awk '/^Mem/{print $2}')"
                            echo "Disco|$(df -h --output=used,size / | tail -1 | awk '{print $1"|"$2}')"
                            echo "Núcleo|Linux $(uname -r)"`]
                        stdout: StdioCollector {
                            onStreamFinished: about.info = text.split("\n").filter(x => x.indexOf("|") > 0).map(x => x.split("|"))
                        }
                    }

                    Repeater {
                        model: about.info
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 12
                            Label { text: Tr.t(modelData[0]); color: Theme.dim; Layout.preferredWidth: 110 }
                            Label {
                                text: modelData.length > 2 ? Tr.t("%1 de %2 usados").arg(modelData[1]).arg(modelData[2]) : modelData[1]
                                Layout.fillWidth: true; elide: Text.ElideRight
                            }
                        }
                    }

                    Heading { text: Tr.t("Idioma de la interfaz") }
                    Choice {
                        options: [
                            { label: Tr.t("Automático"), value: "auto" },
                            { label: "Español", value: "es" },
                            { label: "English", value: "en" }
                        ]
                        current: Settings.s.uiLang
                        onPicked: v => Settings.setLang(v)
                    }

                    Heading { text: Tr.t("Herramientas") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Button {
                            text: Tr.t("Buscar actualizaciones")
                            onClicked: { Ui.launcherOpen = false; Quickshell.execDetached(["mono-updates-window", "now"]); }
                        }
                        Button {
                            text: Tr.t("Actualizar el sistema")
                            onClicked: Jobs.start("update")
                        }
                        Button {
                            text: about.copied ? Tr.t("Copiado") : Tr.t("Copiar esta información")
                            onClicked: {
                                const t = about.info.map(x => Tr.t(x[0]) + ": " + (x.length > 2 ? Tr.t("%1 de %2 usados").arg(x[1]).arg(x[2]) : x[1])).join("\n");
                                Quickshell.execDetached(["wl-copy", t]);
                                about.copied = true;
                                copiedReset.restart();
                            }
                            Timer { id: copiedReset; interval: 2000; onTriggered: about.copied = false }
                        }
                        Button {
                            text: Tr.t("Atajos de teclado")
                            onClicked: { Ui.launcherOpen = false; Niri.action("show-hotkey-overlay"); }
                        }
                    }
                    Hint { text: Tr.t("Buscar mira si hay versiones nuevas del sistema, del kernel, del repo en GitHub y de Flatpak (también se hace solo al entrar, en el último escritorio). Actualizar las descarga y las aplica (pide la contraseña; puede tardar).") }
                    JobCard {}

                    Heading { text: Tr.t("Más opciones") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Button {
                            text: Tr.t("Ajustes avanzados de KDE")
                            onClicked: { Ui.launcherOpen = false; Quickshell.execDetached(["systemsettings"]); }
                        }
                        Button {
                            text: Tr.t("Restablecer estos ajustes")
                            confirm: true
                            onClicked: Settings.reset()
                        }
                    }
                    Hint { text: Tr.t("Restablecer vuelve a los valores del repo (fuentes, impresoras y demás siguen en los ajustes de KDE).") }
                }
            }
        }
    }
}
