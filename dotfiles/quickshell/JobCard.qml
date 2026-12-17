import QtQuick
import QtQuick.Layouts

// Progreso de una tarea de Jobs.qml (aplicar, actualizar, liberar espacio),
// dentro de Ajustes. Solo se ve mientras corre o si acaba de terminar.
Rectangle {
    id: card
    // Mostrar solo para estas tareas (vacío = cualquiera)
    property var kinds: []
    property bool expanded: false
    readonly property bool mine: kinds.length === 0 || kinds.indexOf(Jobs.kind) >= 0
    visible: Jobs.status !== "" && mine
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 20
    radius: 10
    color: Theme.surface
    border.color: Jobs.status === "fail" ? Theme.red : Jobs.status === "ok" ? Theme.nixDark : Theme.line

    component Txt: Text {
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize + 1
        Layout.fillWidth: true
        elide: Text.ElideRight
    }
    component Btn: Rectangle {
        id: b
        property string text
        signal clicked()
        implicitWidth: bt.implicitWidth + 20
        implicitHeight: 26
        radius: 7
        color: bma.containsMouse ? Theme.faint : Theme.bg
        border.color: Theme.line
        Text { id: bt; anchors.centerIn: parent; text: b.text; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize + 1 }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: Jobs.status === "running" ? "\u{F0450}" : Jobs.status === "ok" ? "\u{F012C}" : "\u{F0028}"
                color: Jobs.status === "fail" ? Theme.red : Theme.nix
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 4
                RotationAnimation on rotation {
                    running: Jobs.status === "running"
                    from: 0; to: 360; duration: 1200; loops: Animation.Infinite
                    onStopped: parent.rotation = 0
                }
            }
            Txt {
                font.bold: true
                text: Jobs.title + " · " + (Jobs.status === "running" ? Tr.t("en curso…")
                      : Jobs.status === "ok" ? Tr.t("listo") : Tr.t("ha fallado"))
            }
            Btn { visible: Jobs.status === "running"; text: Tr.t("Cancelar"); onClicked: Jobs.stop() }
            Btn { visible: Jobs.status !== "running"; text: Tr.t("Cerrar"); onClicked: Jobs.clear() }
        }
        Txt { text: Jobs.last; color: Theme.dim; visible: !card.expanded }
        Rectangle {
            visible: card.expanded
            Layout.fillWidth: true
            implicitHeight: 180
            radius: 6
            color: Theme.bg
            clip: true
            Flickable {
                id: fl
                anchors.fill: parent
                anchors.margins: 6
                contentHeight: log.implicitHeight
                onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
                Text {
                    id: log
                    width: fl.width
                    text: Jobs.lines.join("\n")
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    wrapMode: Text.WrapAnywhere
                }
            }
        }
        Text {
            text: card.expanded ? Tr.t("Ocultar detalles") : Tr.t("Ver detalles")
            color: Theme.nix
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.expanded = !card.expanded }
        }
    }
}
