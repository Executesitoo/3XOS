// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · pantalla de inicio de sesión (SDDM, tema QML)
// Fondo: imagen 3XOS. Panel central de cristal con avatar, campo de
// contraseña y botón de sesión. El cristal aquí es estático (SDDM no
// compone con KWin), pero se imita con capas semitransparentes + rim.
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import SddmComponents 2.0 as SDDM

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#0a0e1a"

    // ---------- fondo ----------
    Image {
        anchors.fill: parent
        source: config.Background || "/usr/share/backgrounds/3xos/fondo-3xos.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }
    // Oscurecido suave para legibilidad
    Rectangle {
        anchors.fill: parent
        color: "#0a0e1a"
        opacity: 0.28
    }

    // ---------- reloj ----------
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: root.height * 0.10
        spacing: 4

        Text {
            id: reloj
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#f6f8ff"
            font.family: "Inter"; font.pixelSize: 84; font.weight: Font.Light
            text: Qt.formatTime(new Date(), "HH:mm")
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#e8ecf7"; opacity: 0.85
            font.family: "Inter"; font.pixelSize: 22
            text: Qt.formatDate(new Date(), "dddd d 'de' MMMM").replace(/^./, function (c) { return c.toUpperCase() })
        }
    }
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: reloj.text = Qt.formatTime(new Date(), "HH:mm")
    }

    // ---------- panel de cristal ----------
    Rectangle {
        id: panel
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.height * 0.10
        width: 340
        height: contenido.implicitHeight + 64
        radius: 26
        color: "#ffffff"
        opacity: 0.0

        // Relleno de cristal
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "#12141d"
            opacity: config.GlassOpacity !== undefined ? Number(config.GlassOpacity) : 0.35
        }
        // Rim superior
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.color: "#ffffff"
            border.width: 1
            opacity: 0.35
        }

        ColumnLayout {
            id: contenido
            anchors.fill: parent
            anchors.margins: 32
            spacing: 18

            Image {
                source: config.Logo || "/usr/share/sddm/themes/3xos/logo.png"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            Text {
                text: userModel.lastUser !== "" ? userModel.lastUser : "3XOS"
                color: "#f6f8ff"
                font.family: "Inter"; font.pixelSize: 20; font.weight: Font.DemiBold
                Layout.alignment: Qt.AlignHCenter
            }

            TextField {
                id: campo
                Layout.fillWidth: true
                placeholderText: qsTr("Contraseña")
                echoMode: TextInput.Password
                font.family: "Inter"; font.pixelSize: 14
                color: "#f6f8ff"
                horizontalAlignment: TextInput.AlignHCenter
                background: Rectangle {
                    radius: 12
                    color: "#ffffff"; opacity: 0.14
                    border.color: campo.activeFocus ? (config.AccentColor || "#3dd6b1") : "#ffffff"
                    border.width: 1
                }
                onAccepted: sddm.login(userModel.lastUser, campo.text, sessionModel.lastIndex)
            }

            Button {
                text: qsTr("Iniciar sesión")
                Layout.fillWidth: true
                font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
                contentItem: Text {
                    text: parent.text; color: "#0a0e1a"
                    font: parent.font; horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    radius: 12
                    color: config.AccentColor || "#3dd6b1"
                    opacity: parent.pressed ? 0.8 : 1.0
                }
                onClicked: sddm.login(userModel.lastUser, campo.text, sessionModel.lastIndex)
            }
        }
    }

    // ---------- reloj y acciones abajo ----------
    RowLayout {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 16

        Button {
            text: "Reiniciar"
            flat: true
            contentItem: Text { text: parent.text; color: "#e8ecf7"; font.family: "Inter"; font.pixelSize: 13 }
            onClicked: sddm.reboot()
        }
        Button {
            text: "Apagar"
            flat: true
            contentItem: Text { text: parent.text; color: "#e8ecf7"; font.family: "Inter"; font.pixelSize: 13 }
            onClicked: sddm.powerOff()
        }
    }

    SDDM.Login {
        id: sddm
        onLoginSucceeded: { }
        onLoginFailed: { campo.text = ""; campo.placeholderText = qsTr("Contraseña incorrecta"); }
    }

    Connections {
        target: sddm
        function onLoginFailed() { campo.text = "" }
    }

    Component.onCompleted: campo.forceActiveFocus()
}
