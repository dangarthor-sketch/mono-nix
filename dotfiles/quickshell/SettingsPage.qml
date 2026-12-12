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
        { key: "input",   name: Tr.t("Ratón y teclado"),icon: "󰌌" },
        { key: "power",   name: Tr.t("Energía"),icon: "󰂄" },
        { key: "about",   name: Tr.t("Sistema"),icon: "󱄅" }
    ]

    readonly property bool active: visible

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

    component Button: Rectangle {
        id: bt
        property string text
        signal clicked()
        implicitWidth: btLabel.implicitWidth + 28
        implicitHeight: 32
        radius: 8
        color: btMa.containsMouse ? Theme.faint : Theme.surface
        border.color: Theme.line
        Label { id: btLabel; anchors.centerIn: parent; text: bt.text; font.pixelSize: Theme.fontSize + 1 }
        MouseArea { id: btMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bt.clicked() }
    }

    component Sep: Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4; implicitHeight: 1; color: Theme.line }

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
                                    disp.outputs = Object.values(o).filter(x => x.logical);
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
                            readonly property real scale: Settings.s.scales[modelData.name] || modelData.logical.scale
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
                            Label { text: Tr.t("Tamaño de textos y ventanas") }
                            Choice {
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
                }

                // ════════ Apariencia ════════
                ColumnLayout {
                    id: look
                    visible: page.section === "look"
                    Layout.fillWidth: true
                    spacing: 10
                    property var walls: []

                    // Recargar al entrar en la sección o al abrir el panel ya en ella
                    readonly property bool wantWalls: visible && page.active
                    onWantWallsChanged: if (wantWalls) wallGet.running = true

                    // Fondos del repo (la carpeta del fondo por defecto) y de ~/Imágenes/Fondos
                    Process {
                        id: wallGet
                        command: ["sh", "-c", `
                            repo=$(dirname "$(cat "$HOME/.config/mono-nix/default-wallpaper")")
                            mkdir -p "$HOME/Imágenes/Fondos"
                            find "$repo" "$HOME/Imágenes/Fondos" -maxdepth 1 -type f \\
                                \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) \\
                                ! -iname '*lock*' 2>/dev/null | sort`]
                        stdout: StdioCollector {
                            onStreamFinished: look.walls = text.split("\n").filter(x => x !== "")
                        }
                    }

                    Heading { text: Tr.t("Fondo de pantalla") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: look.walls
                            delegate: Rectangle {
                                id: wall
                                required property string modelData
                                readonly property bool on: Settings.s.wallpaper !== "" ? Settings.s.wallpaper === modelData
                                    : modelData.split("/").pop() === Settings.defaultWallpaper.split("/").pop()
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
                                        source: "file://" + wall.modelData
                                        sourceSize.width: 256
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                }
                                MouseArea {
                                    id: wallMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Settings.setWallpaper(wall.modelData)
                                }
                            }
                        }
                    }
                    Hint { text: Tr.t("Para añadir más fondos, copia imágenes en ~/Imágenes/Fondos.") }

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

                // ════════ Ratón y teclado ════════
                ColumnLayout {
                    id: inp
                    visible: page.section === "input"
                    Layout.fillWidth: true
                    spacing: 10

                    readonly property var layouts: [
                        { label: Tr.t("Español (catalán)"), value: "es:cat" },
                        { label: Tr.t("Español"), value: "es:" },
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

                // ════════ Sistema ════════
                ColumnLayout {
                    id: about
                    visible: page.section === "about"
                    Layout.fillWidth: true
                    spacing: 6
                    property var info: []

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
                            onClicked: Settings.reset()
                        }
                    }
                    Hint { text: Tr.t("Restablecer vuelve a los valores del repo (fuentes, impresoras y demás siguen en los ajustes de KDE).") }
                }
            }
        }
    }
}
