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

    // Flotante: separada de los bordes y en forma de píldora. La ventana empieza
    // en el borde de arriba (para poder hacerla aparecer al ocultarse) y la
    // píldora queda Theme.barMargin por debajo.
    anchors { top: true; left: true; right: true }
    margins { left: Theme.barSide; right: Theme.barSide }
    implicitHeight: Theme.barMargin + Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top

    // ── Autoocultar ──
    // Se esconde si una sola ventana ocupa toda la pantalla (p. ej. el navegador
    // maximizado); si varias comparten la pantalla, se queda. Entonces no reserva
    // espacio y reaparece al llevar el ratón al borde de arriba.
    // Excepción: con una terminal activa a pantalla completa la barra se queda a la
    // vista, pero por encima de la terminal (sin hacerla más pequeña).
    readonly property bool autoHide: Niri.fillsScreen(bar.screen)
    readonly property bool terminalActive: Niri.isTerminal(Niri.activeWindow(bar.screen))
    readonly property bool wantShown: !autoHide || terminalActive || contentHover.hovered || triggerHover.hovered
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
    mask: Region { item: bar.shown ? content : trigger }

    // Transparente (cristal) si el fondo es claro; desenfoque solo en la píldora
    readonly property bool glass: Wallpapers.light
    BackgroundEffect.blurRegion: Region { item: bar.glass && bar.shown ? content : null; radius: Theme.barHeight / 2 }

    Item {
        id: trigger
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 3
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
        implicitHeight: Theme.barHeight - 8
        radius: height / 2
        color: bar.glass ? Theme.surfaceGlass : Theme.surface
        border.color: bar.glass ? Theme.lineGlass : Theme.line
        Behavior on color { ColorAnimation { duration: 300 } }
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 10
        }
    }

    // Mantener vivos los datos del sink de audio por defecto
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    // Contenido de la barra: se desliza hacia arriba al ocultarse
    Item {
        id: content
        width: parent.width
        height: Theme.barHeight
        y: bar.shown ? Theme.barMargin : -height - 2
        opacity: bar.shown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }
        HoverHandler { id: contentHover }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: bar.glass ? Theme.bgGlass : Theme.bgBar
            border.color: bar.glass ? Theme.lineGlass : "#1fffffff"
            Behavior on color { ColorAnimation { duration: 300 } }
        }

        // ── Izquierda: lanzador + escritorios + ventana activa ──
        RowLayout {
            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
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
                Layout.maximumWidth: bar.width / 3
                elide: Text.ElideRight
                color: Theme.dim
                text: Niri.focusedWindow ? (Niri.focusedWindow.title || Niri.focusedWindow.app_id || "") : ""
            }
        }

        // ── Centro: botón de fondos (a la izquierda del reloj) + reloj ──
        Pill {
            id: wallPill
            anchors { right: clock.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            implicitWidth: implicitHeight
            readonly property bool open: Ui.popup === "wall" && Ui.popupScreen === bar.screen.name
            color: open ? Theme.nixDark : bar.glass ? Theme.surfaceGlass : Theme.surface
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
            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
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
        }
    }
}
