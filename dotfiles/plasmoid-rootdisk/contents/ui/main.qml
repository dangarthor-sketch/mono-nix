// % usado de / con el mismo aspecto que los monitores "solo texto" de CPU y RAM.
// Existe porque ksystemstats solo crea sensores de disco para unidades HardDisk:
// en eMMC/SD (mmcblk*) "disk/all/usedPercent" se queda en 0 %.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

PlasmoidItem {
    id: root

    property string usedPercent: "–"
    readonly property bool spanish: Qt.locale().name.startsWith("es")
    readonly property string command: "df --output=pcent / | tail -n 1"

    preferredRepresentation: fullRepresentation

    fullRepresentation: RowLayout {
        spacing: Kirigami.Units.smallSpacing
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth

        FontMetrics { id: metrics; font: Kirigami.Theme.defaultFont }

        Rectangle {
            Layout.preferredWidth: Kirigami.Units.smallSpacing
            Layout.preferredHeight: metrics.height
            color: "#7ebae4"
        }
        PlasmaComponents.Label {
            text: root.spanish ? "Disco" : "Disk"
        }
        PlasmaComponents.Label {
            Layout.leftMargin: Kirigami.Units.largeSpacing * 2
            Layout.preferredWidth: metrics.advanceWidth("100 %")
            horizontalAlignment: Text.AlignRight
            text: root.usedPercent
        }
    }

    P5Support.DataSource {
        id: executable
        engine: "executable"
        onNewData: (source, data) => {
            const pct = parseInt(data["stdout"], 10)
            if (!isNaN(pct))
                root.usedPercent = pct + " %"
            disconnectSource(source)
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: executable.connectSource(root.command)
    }
}
