// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · splash de arranque (KSplash QML)
// Logo 3XOS con respiración suave + barra de progreso fina de cristal.
import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    anchors.fill: parent

    // Fondo degradado con la paleta de la marca
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#0a0e1a" }
            GradientStop { position: 0.55; color: "#111a33" }
            GradientStop { position: 1.0; color: "#0a0e1a" }
        }
    }

    // Halos de color (menta y ámbar) muy difusos
    Rectangle {
        width: root.width * 0.9; height: width; radius: width / 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -root.height * 0.05
        color: "#3dd6b1"; opacity: 0.10
    }
    Rectangle {
        width: root.width * 0.5; height: width; radius: width / 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenterOffset: root.width * 0.22
        color: "#febe3d"; opacity: 0.10
    }

    Image {
        id: logo
        source: "images/3xos.png"
        width: Math.min(root.width, root.height) * 0.22
        height: width
        fillMode: Image.PreserveAspectFit
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.height * 0.05
        smooth: true

        SequentialAnimation on scale {
            running: true
            loops: Animation.Infinite
            NumberAnimation { from: 0.97; to: 1.03; duration: 2200; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.03; to: 0.97; duration: 2200; easing.type: Easing.InOutSine }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: logo.bottom
        anchors.topMargin: 18
        text: "3XOS"
        color: "#f0f4ff"
        font.family: "Inter"
        font.pixelSize: 26
        font.letterSpacing: 8
        font.weight: Font.DemiBold
    }

    // Barra de progreso indeterminada, fina
    Rectangle {
        id: track
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.12
        width: 180; height: 4; radius: 2
        color: "#ffffff"; opacity: 0.18

        Rectangle {
            id: knob
            height: parent.height; radius: 2
            width: 56
            color: "#3dd6b1"
            opacity: 0.95

            SequentialAnimation on x {
                running: true
                loops: Animation.Infinite
                NumberAnimation { from: 0; to: track.width - knob.width; duration: 1400; easing.type: Easing.InOutQuad }
                NumberAnimation { from: track.width - knob.width; to: 0; duration: 1400; easing.type: Easing.InOutQuad }
            }
        }
    }
}
