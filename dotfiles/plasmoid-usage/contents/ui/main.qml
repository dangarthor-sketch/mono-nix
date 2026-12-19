// CPU, RAM y disco (/) en un desplegable: en el panel solo un icono (rojo si
// algo pasa del umbral); al pulsarlo, barras con el % de cada uno.
// Lee /proc y df con el motor "executable" (ksystemstats no ve discos eMMC/SD:
// en mmcblk* "disk/all/usedPercent" se queda en 0 %).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

PlasmoidItem {
    id: root

    property int cpu: 0
    property int ram: 0
    property int disk: 0
    property var lastCpu: null     // [idle, total]
    readonly property bool alert: cpu >= 80 || ram >= 90 || disk >= 90

    readonly property string command:
        "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; df --output=pcent / | tail -n1"

    toolTipMainText: Plasmoid.title
    toolTipSubText: "CPU " + cpu + "% · RAM " + ram + "% · Disco " + disk + "%"

    compactRepresentation: MouseArea {
        Layout.minimumWidth: icon.implicitWidth + Kirigami.Units.smallSpacing * 2
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        PlasmaComponents.Label {
            id: icon
            anchors.centerIn: parent
            text: "\u{F029A}"                 // nf-md-gauge
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: Kirigami.Units.iconSizes.smallMedium
            color: root.alert ? "#e06c75" : "#7ebae4"
        }
    }

    component Stat: RowLayout {
        property string icon
        property string name
        property int value
        property int warn: 90
        readonly property color tint: value >= warn ? "#e06c75" : "#7ebae4"
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing
        PlasmaComponents.Label {
            text: parent.icon
            font.family: "JetBrainsMono Nerd Font"
            color: parent.tint
            Layout.preferredWidth: Kirigami.Units.gridUnit
        }
        PlasmaComponents.Label {
            text: parent.name
            Layout.preferredWidth: Kirigami.Units.gridUnit * 3
        }
        PlasmaComponents.ProgressBar {
            from: 0; to: 100; value: parent.value
            Layout.fillWidth: true
        }
        PlasmaComponents.Label {
            text: parent.value + "%"
            font.family: "JetBrainsMono Nerd Font"
            color: parent.value >= parent.warn ? "#e06c75" : Kirigami.Theme.textColor
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 18
        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        spacing: Kirigami.Units.largeSpacing
        Stat { icon: "\uF4BC"; name: "CPU"; value: root.cpu; warn: 80 }   // nf-oct-cpu
        Stat { icon: "\uEFC5"; name: "RAM"; value: root.ram }             // nf-md-memory
        Stat { icon: "\u{F02CA}"; name: "Disco"; value: root.disk }      // nf-md-harddisk
        PlasmaComponents.Button {
            Layout.alignment: Qt.AlignRight
            icon.name: "utilities-system-monitor"
            text: "Monitor del sistema"
            onClicked: { executable.connectSource("plasma-systemmonitor"); root.expanded = false }
        }
    }

    P5Support.DataSource {
        id: executable
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            if (source !== root.command) return
            const out = data["stdout"] || ""
            const st = out.match(/^cpu\s+(.*)$/m)
            if (st) {
                const n = st[1].trim().split(/\s+/).map(Number)
                const idle = n[3] + (n[4] || 0)
                const total = n.reduce((a, b) => a + b, 0)
                if (root.lastCpu && total > root.lastCpu[1])
                    root.cpu = Math.round(100 * (1 - (idle - root.lastCpu[0]) / (total - root.lastCpu[1])))
                root.lastCpu = [idle, total]
            }
            const mt = out.match(/MemTotal:\s+(\d+)/), ma = out.match(/MemAvailable:\s+(\d+)/)
            if (mt && ma) root.ram = Math.round(100 * (1 - Number(ma[1]) / Number(mt[1])))
            const dk = out.match(/(\d+)%\s*$/)
            if (dk) root.disk = Number(dk[1])
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: executable.connectSource(root.command)
    }
}
