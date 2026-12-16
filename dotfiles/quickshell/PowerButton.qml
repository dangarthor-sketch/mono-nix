import QtQuick
import QtQuick.Layouts

// Botón del pie del menú de inicio (icono; muestra el texto al pasar el ratón).
// Con `confirm`, el primer clic solo pide confirmación («Pulsa otra vez») y el
// segundo, en menos de 3 s, lo hace: así un clic sin querer no apaga el equipo.
Rectangle {
    id: pb
    property string icon
    property string label
    property bool danger: false
    property bool confirm: false
    property bool armed: false
    signal clicked()
    readonly property bool expanded: pbMa.containsMouse || armed
    Layout.preferredHeight: 36
    Layout.preferredWidth: expanded ? pbRow.implicitWidth + 24 : 36
    radius: 8
    color: armed ? "#33ff3b30" : pbMa.containsMouse ? (danger ? "#33ff3b30" : Theme.surface) : "transparent"
    onVisibleChanged: armed = false
    Timer { id: disarm; interval: 3000; onTriggered: pb.armed = false }
    clip: true
    Behavior on Layout.preferredWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Row {
        id: pbRow
        anchors.verticalCenter: parent.verticalCenter
        x: 10
        spacing: 8
        Text {
            text: pb.icon
            color: pb.armed ? Theme.red : pbMa.containsMouse ? (pb.danger ? Theme.red : Theme.nix) : Theme.dim
            font.family: Theme.font
            font.pixelSize: 17
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: pb.expanded
            text: pb.armed ? Tr.t("%1: pulsa otra vez").arg(pb.label) : pb.label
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
        onClicked: {
            if (pb.confirm && !pb.armed) { pb.armed = true; disarm.restart(); return; }
            pb.armed = false;
            pb.clicked();
        }
    }
}
