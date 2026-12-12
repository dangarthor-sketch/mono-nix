import QtQuick
import QtQuick.Layouts

// Botón del pie del menú de inicio (icono; muestra el texto al pasar el ratón)
Rectangle {
    id: pb
    property string icon
    property string label
    property bool danger: false
    signal clicked()
    Layout.preferredHeight: 36
    Layout.preferredWidth: pbMa.containsMouse ? pbRow.implicitWidth + 24 : 36
    radius: 8
    color: pbMa.containsMouse ? (danger ? "#33ff3b30" : Theme.surface) : "transparent"
    clip: true
    Behavior on Layout.preferredWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Row {
        id: pbRow
        anchors.verticalCenter: parent.verticalCenter
        x: 10
        spacing: 8
        Text {
            text: pb.icon
            color: pbMa.containsMouse ? (pb.danger ? Theme.red : Theme.nix) : Theme.dim
            font.family: Theme.font
            font.pixelSize: 17
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: pbMa.containsMouse
            text: pb.label
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 1
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: pbMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pb.clicked()
    }
}
