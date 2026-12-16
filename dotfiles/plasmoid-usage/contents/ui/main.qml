// CPU, RAM y disco (/) como icono + % (Nerd Font), compacto para el panel.
// Lee /proc y df con el motor "executable" (ksystemstats no ve discos eMMC/SD:
// en mmcblk* "disk/all/usedPercent" se queda en 0 %).
// Clic: abre el Monitor del sistema.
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

    readonly property string command:
        "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; df --output=pcent / | tail -n1"

    preferredRepresentation: fullRepresentation

    component Stat: RowLayout {
        property string icon
        property int value
        property int warn: 90
        spacing: Kirigami.Units.smallSpacing
        PlasmaComponents.Label {
            text: parent.icon
            font.family: "JetBrainsMono Nerd Font"
            color: parent.value >= parent.warn ? "#e06c75" : "#7ebae4"
        }
        PlasmaComponents.Label {
            text: parent.value + "%"
            font.family: "JetBrainsMono Nerd Font"
            color: parent.value >= parent.warn ? "#e06c75" : Kirigami.Theme.textColor
        }
    }

    fullRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth
        Layout.preferredWidth: row.implicitWidth
        cursorShape: Qt.PointingHandCursor
        onClicked: executable.connectSource("plasma-systemmonitor")
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Kirigami.Units.largeSpacing
            Stat { icon: ""; value: root.cpu; warn: 80 }      // nf-oct-cpu
            Stat { icon: ""; value: root.ram }                // nf-md-memory
            Stat { icon: "\u{F02CA}"; value: root.disk }            // nf-md-harddisk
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
