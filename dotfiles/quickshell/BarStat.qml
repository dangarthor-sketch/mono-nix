import QtQuick
import QtQuick.Layouts

// Cifra de la barra (CPU, RAM, disco) que abre su desplegable al hacer clic
Text {
    id: st
    property string popup
    property string screenName
    readonly property bool open: Ui.popup === popup && Ui.popupScreen === screenName

    color: open ? Theme.nix : Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize + 3
    verticalAlignment: Text.AlignVCenter
    Layout.preferredHeight: Theme.barHeight - 8
    leftPadding: 4
    rightPadding: 4

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Ui.togglePopup(st.popup, st, st.screenName)
    }
}
