import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Networking
import Quickshell.Bluetooth

// Barra superior Mono Nix (una por pantalla)
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    // Fina, cuadrada y pegada a los bordes, del color del tema
    anchors { top: Ui.barPos === "top"; bottom: Ui.barPos === "bottom"; left: true; right: true }
    implicitHeight: Ui.barSize
    color: "transparent"
    // Oculta = sin ventana
    visible: shown
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top

    // ── Autoocultar ──
    // Se esconde si una sola ventana ocupa toda la pantalla (p. ej. el navegador
    // maximizado); si varias comparten la pantalla, se queda. Entonces no reserva
    // espacio y reaparece al llevar el ratón al borde de arriba.
    // (todo junto: como en un escritorio estándar, no se oculta nunca)
    readonly property bool autoHide: !Ui.merged && Niri.fillsScreen(bar.screen)
    readonly property bool wantShown: !autoHide || contentHover.hovered || triggerHover.hovered
                                      || Ui.launcherOpen
                                      || (Ui.popup !== "" && Ui.popupScreen === bar.screen.name)
    property bool shown: true
    onWantShownChanged: {
        if (wantShown) { hideTimer.stop(); shown = true; }
        else hideTimer.restart();
    }
    Timer {
        id: hideTimer
        interval: 600
        onTriggered: if (!bar.wantShown) bar.shown = false
    }
    exclusionMode: autoHide ? ExclusionMode.Normal : ExclusionMode.Auto
    exclusiveZone: 0

    // Franja invisible en su borde (arriba o abajo) para hacerla aparecer al estar
    // oculta (ventana aparte y sin cristal)
    PanelWindow {
        screen: bar.screen
        anchors { top: Ui.barPos === "top"; bottom: Ui.barPos === "bottom"; left: true; right: true }
        implicitHeight: 2
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        visible: bar.autoHide
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.layer: WlrLayer.Top
        HoverHandler { id: triggerHover }
    }

    component Label: Text {
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize + 3
        verticalAlignment: Text.AlignVCenter
    }

    component Pill: Rectangle {
        default property alias content: row.data
        property alias spacing: row.spacing
        implicitWidth: row.implicitWidth + 20
        implicitHeight: Theme.barHeight - 6
        radius: height / 2
        color: Theme.surface
        border.color: Theme.line
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 10
        }
    }

    // Mantener vivos los datos del sink de audio por defecto
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    // Contenido de la barra
    Item {
        id: content
        width: parent.width
        height: Ui.barSize
        HoverHandler { id: contentHover }

        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            // línea fina del lado de las ventanas para separarla de ellas
            Rectangle { width: parent.width; height: 1; y: Ui.barPos === "top" ? parent.height - 1 : 0; color: Theme.line }
        }

        // ── Izquierda: lanzador + escritorios + ventana activa ──
        RowLayout {
            id: leftRow
            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
            onWidthChanged: Ui.barLeftEnd = x + width
            Component.onCompleted: Ui.barLeftEnd = x + width
            spacing: 8

            Pill {
                id: launcher
                Label {
                    text: ""
                    color: Theme.nix
                    font.pixelSize: Theme.fontSize + 6
                }
                MouseArea {
                    parent: launcher
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Ui.launcherOpen = !Ui.launcherOpen
                }
            }

            Pill {
                id: wsPill
                spacing: 6
                Repeater {
                    model: Niri.workspaces.filter(w => !bar.screen || w.output === bar.screen.name)
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: modelData.is_active
                        implicitWidth: active ? 22 : 10
                        implicitHeight: 10
                        radius: 5
                        color: active ? Theme.nix
                             : Niri.hasWindows(modelData.id) ? Theme.dim : Theme.faint
                        Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 150 } }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Niri.focusWorkspace(modelData)
                        }
                    }
                }
            }

            Label {
                visible: !Ui.merged          // todo junto: ahí van las apps
                // Solo el hueco libre hasta el botón de fondos: nunca pisa el centro
                Layout.maximumWidth: Math.max(0, wallPill.x - 16 - leftRow.x
                                              - launcher.width - wsPill.width - 2 * leftRow.spacing)
                elide: Text.ElideRight
                color: Theme.dim
                text: Niri.focusedWindow ? (Niri.focusedWindow.title || Niri.focusedWindow.app_id || "") : ""
            }
        }

        // ── Centro: botón de fondos (a la izquierda del reloj) + reloj ──
        Pill {
            id: wallPill
            visible: !Ui.merged
            anchors { right: clock.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            implicitWidth: implicitHeight
            readonly property bool open: Ui.popup === "wall" && Ui.popupScreen === bar.screen.name
            color: open ? Theme.nixDark : Theme.surface
            Label { text: "󰸉"; color: wallPill.open ? Theme.fg : Theme.nix }
            MouseArea {
                parent: wallPill
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.togglePopup("wall", wallPill, bar.screen.name)
            }
        }

        // ── Centro: reloj ──
        Label {
            id: clock
            visible: !Ui.merged          // todo junto: el reloj va a la derecha
            anchors.centerIn: parent
            font.bold: true
            SystemClock { id: sysClock; precision: Settings.s.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
            // Formato elegido en Ajustes → Barra y reloj
            text: Qt.locale(Tr.lang === "es" ? "es_ES" : "en_US").toString(sysClock.date,
                (Settings.s.clockDate ? "ddd d MMM  " : "")
                + (Settings.s.clock24 ? "HH:mm" : "h:mm") + (Settings.s.clockSeconds ? ":ss" : "")
                + (Settings.s.clock24 ? "" : " AP"))
        }

        // ── Derecha: bandeja, CPU/RAM, volumen, batería ──
        RowLayout {
            id: rightRow
            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
            onXChanged: Ui.barRightStart = x
            Component.onCompleted: Ui.barRightStart = x
            spacing: 8

            Pill {
                visible: SystemTray.items.values.length > 0
                spacing: 8
                Repeater {
                    model: SystemTray.items
                    delegate: IconImage {
                        id: trayIcon
                        required property SystemTrayItem modelData
                        implicitSize: 16
                        source: modelData.icon
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.MiddleButton) {
                                    trayIcon.modelData.secondaryActivate();
                                } else if (mouse.button === Qt.RightButton || trayIcon.modelData.onlyMenu) {
                                    if (trayIcon.modelData.hasMenu) {
                                        const p = trayIcon.mapToItem(null, 0, trayIcon.height);
                                        trayIcon.modelData.display(bar, p.x, p.y + 6);
                                    }
                                } else {
                                    trayIcon.modelData.activate();
                                }
                            }
                            onWheel: wheel => trayIcon.modelData.scroll(wheel.angleDelta.y / 120, false)
                        }
                    }
                }
            }

            // Grabando la pantalla: clic = detener
            Pill {
                id: recPill
                visible: Ui.recording
                color: "#33ff3b30"
                border.color: Theme.red
                Label { text: "\u{F044A} " + Ui.recordTime; color: Theme.red }
                MouseArea { parent: recPill; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.tool("rec-stop") }
            }

            // Tarea de mantenimiento en marcha (actualizar, aplicar, limpiar): clic = ver progreso
            Pill {
                id: jobPill
                visible: Jobs.status === "running"
                Label {
                    text: "\u{F0450}"
                    color: Theme.nix
                    RotationAnimation on rotation { running: jobPill.visible; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
                }
                Label { text: Jobs.title; font.pixelSize: Theme.fontSize + 1 }
                MouseArea { parent: jobPill; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: Ui.openSettings(Jobs.kind === "gc" ? "storage" : Jobs.kind === "apply" ? "apps" : "about") }
            }

            // Herramientas: capturas, grabación, selector de color y portapapeles
            Pill {
                id: toolsPill
                implicitWidth: implicitHeight
                readonly property bool open: Ui.popup === "tools" && Ui.popupScreen === bar.screen.name
                color: open ? Theme.nixDark : Theme.surface
                Label { text: "\u{F1064}"; color: toolsPill.open ? Theme.fg : Theme.nix }
                MouseArea { parent: toolsPill; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: Ui.togglePopup("tools", toolsPill, bar.screen.name) }
            }

            // CPU, RAM y disco: cada uno abre su desplegable con el detalle
            // No molestar: clic = desactivar
            Pill {
                id: dndPill
                visible: Ui.dnd
                Label { text: "󰂛"; color: Theme.nix }
                MouseArea {
                    parent: dndPill
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Ui.setDnd(false)
                }
            }

            Pill {
                id: sysPill
                visible: Settings.s.barStats
                spacing: 4
                BarStat {
                    popup: "cpu"; screenName: bar.screen.name
                    text: " " + Math.round(SysInfo.cpu) + "%"
                    color: open ? Theme.nix : SysInfo.cpu > 80 ? Theme.red : Theme.fg
                }
                BarStat { popup: "ram"; screenName: bar.screen.name; text: " " + SysInfo.memUsed.toFixed(1) + "G" }
                BarStat {
                    popup: "disk"; screenName: bar.screen.name
                    text: "󰋊 " + Math.round(SysInfo.disk) + "%"
                    color: open ? Theme.nix : SysInfo.disk > 90 ? Theme.red : Theme.fg
                }
            }

            // Wifi: icono según señal + nombre de la red
            Pill {
                id: wifiPill
                readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
                readonly property var net: dev ? dev.networks.values.find(n => n.connected) || null : null
                readonly property real s: net ? net.signalStrength : 0
                Label {
                    color: wifiPill.net ? Theme.fg : Theme.dim
                    text: !Networking.wifiEnabled ? "󰤮"
                        : !wifiPill.net ? "󰤯"
                        : wifiPill.s > 0.75 ? "󰤨" : wifiPill.s > 0.5 ? "󰤥" : wifiPill.s > 0.25 ? "󰤢" : "󰤟"
                }
                Label {
                    visible: wifiPill.net !== null
                    text: wifiPill.net ? wifiPill.net.name : ""
                    Layout.maximumWidth: 120
                    elide: Text.ElideRight
                }
                MouseArea {
                    parent: wifiPill
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Ui.togglePopup("wifi", wifiPill, bar.screen.name)
                }
            }

            // Bluetooth: icono + nº de dispositivos conectados
            Pill {
                id: btPill
                readonly property var adapter: Bluetooth.defaultAdapter
                readonly property bool on: adapter !== null && adapter.enabled
                readonly property int connected: adapter ? adapter.devices.values.filter(d => d.connected).length : 0
                visible: adapter !== null
                Label {
                    color: btPill.connected > 0 ? Theme.nix : btPill.on ? Theme.fg : Theme.dim
                    text: !btPill.on ? "󰂲" : btPill.connected > 0 ? "󰂱" : "󰂯"
                }
                Label { visible: btPill.connected > 0; text: btPill.connected }
                MouseArea {
                    parent: btPill
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Ui.togglePopup("bluetooth", btPill, bar.screen.name)
                }
            }

            // Volumen: clic = menú con deslizadores · rueda = subir/bajar · clic central = silenciar
            Pill {
                id: vol
                readonly property var sink: Pipewire.defaultAudioSink
                readonly property real level: sink && sink.audio ? sink.audio.volume : 0
                readonly property bool muted: !sink || !sink.audio || sink.audio.muted
                Label {
                    color: vol.muted ? Theme.dim : Theme.fg
                    text: (vol.muted ? "󰝟" : vol.level > 0.5 ? "󰕾" : vol.level > 0 ? "󰖀" : "󰕿")
                          + " " + Math.round(vol.level * 100) + "%"
                }
                MouseArea {
                    parent: vol
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton) {
                            if (vol.sink && vol.sink.audio) vol.sink.audio.muted = !vol.sink.audio.muted;
                        } else if (mouse.button === Qt.RightButton) {
                            Quickshell.execDetached(["pavucontrol"]);
                        } else {
                            Ui.togglePopup("volume", vol, bar.screen.name);
                        }
                    }
                    onWheel: wheel => {
                        if (!vol.sink || !vol.sink.audio) return;
                        const v = vol.sink.audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05);
                        vol.sink.audio.volume = Math.max(0, Math.min(1, v));
                    }
                }
            }

            Pill {
                id: batt
                readonly property var dev: UPower.displayDevice
                readonly property real pct: dev ? dev.percentage * 100 : 0
                readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging
                                                         || dev.state === UPowerDeviceState.FullyCharged)
                visible: dev && dev.isLaptopBattery
                Label {
                    color: batt.charging ? Theme.green : batt.pct < 15 ? Theme.red : Theme.fg
                    text: (batt.charging ? "󰂄"
                           : batt.pct > 90 ? "󰁹" : batt.pct > 70 ? "󰂁" : batt.pct > 50 ? "󰁿"
                           : batt.pct > 30 ? "󰁽" : batt.pct > 15 ? "󰁻" : "󰂃")
                          + " " + Math.round(batt.pct) + "%"
                }
            }

            // Todo junto: reloj al final, como en un escritorio estándar
            Label {
                visible: Ui.merged
                Layout.leftMargin: 2
                Layout.rightMargin: 6
                font.bold: true
                text: clock.text
            }
        }
    }
}
