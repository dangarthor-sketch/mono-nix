// Mono Nix — tema de SDDM (Qt 6).
// Mismo fondo que GRUB (copo de NixOS en cristal, scripts/gen_boot.py) y una
// tarjeta de cristal desenfocado a la izquierda: reloj, usuario, contraseña y
// sesión. Abajo a la derecha, suspender / reiniciar / apagar.
// Probar sin cerrar sesión:  sddm-greeter-qt6 --test-mode --theme <este directorio>
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#08090b"

    // ── paleta (igual que Theme.qml de Quickshell) ──────────────────
    readonly property color fg: "#ebebeb"
    readonly property color dim: "#8c8c8c"
    readonly property color faint: "#4a4a4a"
    readonly property color accent: config.accent || "#7ebae4"
    readonly property color accentDark: config.accentDark || "#5277c3"
    readonly property color danger: "#f07178"
    readonly property string font: config.font || "JetBrainsMono Nerd Font"
    // textos en español o inglés según el idioma del sistema
    readonly property bool es: Qt.locale().name.startsWith("es")
    function tr(esText, enText) { return es ? esText : enText }
    // escala: todo está pensado para 1080 px de alto
    readonly property real u: Math.max(0.75, height / 1080)

    // ── usuario y sesión elegidos ───────────────────────────────────
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    readonly property var user: users.count, users.itemAt(userIndex)
    readonly property string userName: user ? user.uName : ""
    readonly property var session: sessions.count, sessions.itemAt(sessionIndex)
    property bool busy: false

    // Repeaters ocultos: solo sirven para leer los roles de los modelos de SDDM
    Item {
        visible: false
    Repeater {
        id: users
        model: userModel
        delegate: Item {
            required property string name
            required property string realName
            required property string icon
            readonly property string uName: name
            readonly property string uReal: realName !== "" ? realName : name
            readonly property string uIcon: icon
        }
    }
    Repeater {
        id: sessions
        model: sessionModel
        delegate: Item {
            required property string name
            readonly property string sName: name
        }
    }
    }

    function login() {
        if (busy || userName === "")
            return
        busy = true
        error.text = ""
        sddm.login(userName, password.text, sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            busy = false
            password.text = ""
            error.text = root.tr("contraseña incorrecta", "wrong password")
            shake.restart()
            password.forceActiveFocus()
        }
        function onLoginSucceeded() {
            fadeOut.start()
        }
    }

    // ── fondo ───────────────────────────────────────────────────────
    Image {
        id: bg
        anchors.fill: parent
        source: config.background || "background.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        smooth: true
    }

    // clic fuera de la tarjeta: cierra la lista de sesiones
    MouseArea {
        anchors.fill: parent
        enabled: sessionMenu.visible
        onClicked: sessionMenu.visible = false
    }

    // ── tarjeta de cristal ─────────────────────────────────────────
    Item {
        id: card
        width: 520 * u
        height: content.implicitHeight + 96 * u
        x: Math.round(root.width * 0.078)
        y: Math.round((root.height - height) / 2)
        opacity: 0
        transform: Translate { id: cardShift; x: -24 * u }

        // sombra
        RectangularShadow {
            anchors.fill: parent
            radius: glassMask.radius
            blur: 60 * u
            offset.y: 18 * u
            color: "#a0000000"
        }

        // lo que hay detrás, desenfocado y recortado con esquinas redondas
        ShaderEffectSource {
            id: behind
            anchors.fill: parent
            sourceItem: bg
            sourceRect: Qt.rect(card.x, card.y, card.width, card.height)
            visible: false
        }
        Rectangle {
            id: glassMask
            anchors.fill: parent
            radius: 28 * u
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: parent
            source: behind
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: -0.2
            maskEnabled: true
            maskSource: glassMask
        }
        Rectangle {
            anchors.fill: parent
            radius: glassMask.radius
            color: "#a60c0d10"
            border.width: 1
            border.color: "#1fffffff"
        }
        // brillo fino arriba
        Rectangle {
            x: glassMask.radius; width: parent.width - 2 * x
            y: 1; height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#00ffffff" }
                GradientStop { position: 0.5; color: "#40ffffff" }
                GradientStop { position: 1; color: "#00ffffff" }
            }
        }

        Column {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 48 * u }
            spacing: 0

            // reloj
            Text {
                id: clock
                text: Qt.formatTime(new Date(), "HH:mm")
                color: root.fg
                font { family: root.font; pixelSize: 84 * u; weight: Font.ExtraBold; letterSpacing: -2 * u }
                Timer {
                    interval: 1000; running: true; repeat: true; triggeredOnStart: true
                    onTriggered: {
                        const d = new Date()
                        clock.text = Qt.formatTime(d, "HH:mm")
                        date.text = Qt.locale().toString(d, root.es ? "dddd, d 'de' MMMM" : "dddd, MMMM d")
                    }
                }
            }
            Text {
                id: date
                color: root.accent
                font { family: root.font; pixelSize: 17 * u }
                bottomPadding: 32 * u
            }

            Rectangle { width: parent.width; height: 1; color: "#14ffffff" }
            Item { width: 1; height: 32 * u }

            // usuario
            Row {
                spacing: 20 * u
                Item {
                    id: avatar
                    width: 76 * u; height: width
                    readonly property string path: root.user ? root.user.uIcon : ""
                    readonly property bool custom: path !== "" && path.indexOf("/sddm/faces/") < 0 && face.status === Image.Ready

                    // anillo con degradado de acento
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        gradient: Gradient {
                            GradientStop { position: 0; color: root.accent }
                            GradientStop { position: 1; color: root.accentDark }
                        }
                    }
                    Rectangle {
                        anchors { fill: parent; margins: 3 * u }
                        radius: width / 2
                        color: "#101216"
                        Text {
                            anchors.centerIn: parent
                            visible: !avatar.custom
                            text: root.user ? root.user.uReal.charAt(0).toUpperCase() : ""
                            color: root.fg
                            font { family: root.font; pixelSize: 30 * u; weight: Font.Bold }
                        }
                    }
                    Image {
                        id: face
                        anchors { fill: parent; margins: 5 * u }
                        source: avatar.path !== "" ? "file://" + avatar.path : ""
                        fillMode: Image.PreserveAspectCrop
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                    }
                    Rectangle {
                        id: faceMask
                        anchors.fill: face
                        radius: width / 2
                        visible: false
                        layer.enabled: true
                    }
                    MultiEffect {
                        anchors.fill: face
                        source: face
                        visible: avatar.custom
                        maskEnabled: true
                        maskSource: faceMask
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: content.width - avatar.width - 20 * u
                    spacing: 4 * u
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.user ? root.user.uReal : ""
                        color: root.fg
                        font { family: root.font; pixelSize: 24 * u; weight: Font.Bold }
                    }
                    Row {
                        spacing: 10 * u
                        Text {
                            text: (root.user ? "@" + root.user.uName : "") + (sddm.hostName !== "" ? "  ·  " + sddm.hostName : "")
                            color: root.dim
                            font { family: root.font; pixelSize: 14 * u }
                        }
                        // cambiar de usuario si hay más de uno
                        Text {
                            visible: userModel.count > 1
                            text: "\u{f0004}  " + root.tr("cambiar", "switch")
                            color: switchArea.containsMouse ? root.accent : root.faint
                            font { family: root.font; pixelSize: 14 * u }
                            MouseArea {
                                id: switchArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.userIndex = (root.userIndex + 1) % userModel.count; password.forceActiveFocus() }
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: 28 * u }

            // contraseña
            Rectangle {
                id: field
                width: parent.width
                height: 56 * u
                radius: 16 * u
                color: password.activeFocus ? "#0fffffff" : "#08ffffff"
                border.width: 1
                border.color: error.text !== "" ? root.danger
                            : password.activeFocus ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.7)
                            : "#1fffffff"
                Behavior on border.color { ColorAnimation { duration: 160 } }
                Behavior on color { ColorAnimation { duration: 160 } }
                transform: Translate { id: shakeX }

                Text {
                    id: lockIcon
                    anchors { left: parent.left; leftMargin: 20 * u; verticalCenter: parent.verticalCenter }
                    text: "\u{f033e}"
                    color: password.activeFocus ? root.accent : root.dim
                    font { family: root.font; pixelSize: 20 * u }
                }
                TextInput {
                    id: password
                    anchors { left: lockIcon.right; leftMargin: 14 * u; right: go.left; rightMargin: 12 * u; verticalCenter: parent.verticalCenter }
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    passwordMaskDelay: 0
                    color: root.fg
                    selectionColor: root.accentDark
                    font { family: root.font; pixelSize: 18 * u; letterSpacing: 3 * u }
                    focus: true
                    clip: true
                    enabled: !root.busy
                    cursorDelegate: Rectangle {
                        width: 2 * u; color: root.accent
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite; running: password.activeFocus
                            NumberAnimation { to: 0; duration: 530; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 1; duration: 530; easing.type: Easing.InOutQuad }
                        }
                    }
                    onTextEdited: error.text = ""
                    onAccepted: root.login()
                    Keys.onEscapePressed: text = ""
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: password.text === ""
                        text: root.tr("contraseña", "password")
                        color: root.faint
                        font { family: root.font; pixelSize: 17 * u }
                    }
                }
                // botón de entrar
                Rectangle {
                    id: go
                    anchors { right: parent.right; rightMargin: 8 * u; verticalCenter: parent.verticalCenter }
                    width: 40 * u; height: width
                    radius: 12 * u
                    color: goArea.pressed ? root.accentDark : password.text !== "" ? root.accent : "#14ffffff"
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Text {
                        anchors.centerIn: parent
                        text: root.busy ? "\u{f0450}" : "\u{f0054}"
                        color: password.text !== "" ? "#0a0a0a" : root.dim
                        font { family: root.font; pixelSize: 20 * u; weight: Font.Bold }
                        RotationAnimation on rotation { running: root.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                    }
                    MouseArea {
                        id: goArea
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.login()
                    }
                }
            }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeX; property: "x"; to: -10 * u; duration: 50 }
                NumberAnimation { target: shakeX; property: "x"; to: 10 * u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: -6 * u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 4 * u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
            }

            // aviso de error / bloq mayús
            Item {
                width: parent.width
                height: 34 * u
                Text {
                    id: error
                    anchors { left: parent.left; leftMargin: 4 * u; verticalCenter: parent.verticalCenter }
                    color: root.danger
                    font { family: root.font; pixelSize: 14 * u }
                    text: ""
                }
                Text {
                    anchors { right: parent.right; rightMargin: 4 * u; verticalCenter: parent.verticalCenter }
                    visible: keyboard.capsLock
                    text: "\u{f0632}  " + root.tr("bloq mayús", "caps lock")
                    color: "#f2d16b"
                    font { family: root.font; pixelSize: 14 * u }
                }
            }

            // sesión
            Rectangle {
                id: sessionBtn
                width: parent.width
                height: 48 * u
                radius: 14 * u
                color: sessionArea.containsMouse || sessionMenu.visible ? "#0fffffff" : "transparent"
                border.width: 1
                border.color: "#14ffffff"
                Behavior on color { ColorAnimation { duration: 120 } }
                Text {
                    id: sessionIcon
                    anchors { left: parent.left; leftMargin: 18 * u; verticalCenter: parent.verticalCenter }
                    text: "\u{f0379}"
                    color: root.accent
                    font { family: root.font; pixelSize: 18 * u }
                }
                Text {
                    anchors { left: sessionIcon.right; leftMargin: 12 * u; verticalCenter: parent.verticalCenter }
                    text: root.session ? root.session.sName : ""
                    color: root.fg
                    font { family: root.font; pixelSize: 15 * u }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 18 * u; verticalCenter: parent.verticalCenter }
                    text: sessionMenu.visible ? "\u{f0143}" : "\u{f0140}"
                    color: root.dim
                    font { family: root.font; pixelSize: 18 * u }
                }
                MouseArea {
                    id: sessionArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sessionMenu.visible = !sessionMenu.visible
                }
            }
        }

        // lista de sesiones (se abre debajo del botón, fuera de la tarjeta)
        Rectangle {
            id: sessionMenu
            visible: false
            x: content.x
            y: content.y + sessionBtn.y + sessionBtn.height + 8 * u
            width: content.width
            height: menuCol.implicitHeight + 12 * u
            radius: 14 * u
            color: "#f0121418"
            border.width: 1
            border.color: "#1fffffff"
            z: 10
            Column {
                id: menuCol
                anchors { fill: parent; margins: 6 * u }
                Repeater {
                    model: sessionModel
                    delegate: Rectangle {
                        required property string name
                        required property int index
                        width: menuCol.width
                        height: 40 * u
                        radius: 10 * u
                        color: itemArea.containsMouse ? "#14ffffff" : "transparent"
                        Text {
                            anchors { left: parent.left; leftMargin: 14 * u; verticalCenter: parent.verticalCenter }
                            text: (index === root.sessionIndex ? "\u{f012c}  " : "     ") + name
                            color: index === root.sessionIndex ? root.accent : root.fg
                            font { family: root.font; pixelSize: 15 * u }
                        }
                        MouseArea {
                            id: itemArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.sessionIndex = index; sessionMenu.visible = false; password.forceActiveFocus() }
                        }
                    }
                }
            }
        }
    }

    // ── botones de energía ─────────────────────────────────────────
    Row {
        id: power
        anchors { right: parent.right; bottom: parent.bottom; margins: 40 * u }
        spacing: 14 * u
        opacity: 0
        Repeater {
            model: [
                { icon: "\u{f04b2}", label: root.tr("suspender", "sleep"), ok: sddm.canSuspend, act: function () { sddm.suspend() } },
                { icon: "\u{f0709}", label: root.tr("reiniciar", "restart"), ok: sddm.canReboot, act: function () { sddm.reboot() } },
                { icon: "\u{f0425}", label: root.tr("apagar", "shut down"), ok: sddm.canPowerOff, act: function () { sddm.powerOff() } }
            ]
            delegate: Column {
                required property var modelData
                visible: modelData.ok
                width: 72 * u
                spacing: 8 * u
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 52 * u; height: width
                    radius: width / 2
                    color: btn.pressed ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
                         : btn.containsMouse ? "#1fffffff" : "#0dffffff"
                    border.width: 1
                    border.color: btn.containsMouse ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.6) : "#1affffff"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.icon
                        color: btn.containsMouse ? root.fg : root.dim
                        font { family: root.font; pixelSize: 22 * u }
                    }
                    MouseArea {
                        id: btn
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.act()
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.label
                    color: btn.containsMouse ? root.dim : "transparent"
                    font { family: root.font; pixelSize: 12 * u }
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
            }
        }
    }

    // ── marca abajo a la izquierda ─────────────────────────────────
    Row {
        id: brand
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: card.x; bottomMargin: 48 * u }
        spacing: 12 * u
        opacity: 0
        Image {
            source: "logo.png"
            width: 22 * u; height: width
            sourceSize: Qt.size(64, 64)
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: "NixOS"
            color: root.dim
            font { family: root.font; pixelSize: 14 * u; weight: Font.Bold }
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // ── animaciones de entrada y salida ────────────────────────────
    ParallelAnimation {
        running: true
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 600; easing.type: Easing.OutCubic }
        NumberAnimation { target: cardShift; property: "x"; to: 0; duration: 700; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 250 }
            ParallelAnimation {
                NumberAnimation { target: power; property: "opacity"; to: 1; duration: 500 }
                NumberAnimation { target: brand; property: "opacity"; to: 1; duration: 500 }
            }
        }
    }
    Rectangle {
        id: blackout
        anchors.fill: parent
        color: "black"
        opacity: 0
        NumberAnimation on opacity { id: fadeOut; running: false; to: 1; duration: 350 }
    }

    Component.onCompleted: password.forceActiveFocus()
}
