// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · diapositivas de la página de progreso del instalador
//
// API 2 de Calamares (verificado contra src/branding/default/show.qml de
// Calamares 3.4.2): se importa calamares.slideshow, se declara un Presentation
// con Slides y un Timer que pasa de una a otra.
//
// Las diapositivas cuentan lo que hace 3XOS mientras se instala. El texto es
// estático y no promete nada que no esté en el sistema: si algo falla, la
// instalación lo dice en la página de progreso.

import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation {
    id: presentacion

    function siguiente() {
        presentacion.goToNextSlide();
    }

    Timer {
        id: temporizador
        interval: 6000
        running: presentacion.activatedInCalamares
        repeat: true
        onTriggered: siguiente()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0E1626"
        }
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.8, 560)
            spacing: 18
            Image {
                source: "logo.png"
                width: 96; height: 96
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: "#EDF1F2"
                font.pixelSize: 26
                font.weight: Font.Light
                text: qsTr("Se está instalando 3XOS")
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: "#3DD6B1"
                font.pixelSize: 15
                text: qsTr("Arch Linux con Plasma 6 y el cristal de 3XOS")
            }
        }
    }

    Slide {
        Rectangle { anchors.fill: parent; color: "#0E1626" }
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.8, 620)
            spacing: 14
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: "#FEBE3D"
                font.pixelSize: 13
                text: qsTr("CRISTAL")
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "#EDF1F2"
                font.pixelSize: 19
                text: qsTr("La barra, el dock y los menús refractan el fondo. " +
                           "La intensidad se ajusta con un deslizador en el Centro de control.")
            }
        }
    }

    Slide {
        Rectangle { anchors.fill: parent; color: "#0E1626" }
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.8, 620)
            spacing: 14
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: "#FEBE3D"
                font.pixelSize: 13
                text: qsTr("BUSCAR")
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "#EDF1F2"
                font.pixelSize: 19
                text: qsTr("Meta + Espacio abre el buscador: apps, archivos y ajustes " +
                           "desde el teclado.")
            }
        }
    }

    Slide {
        Rectangle { anchors.fill: parent; color: "#0E1626" }
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.8, 620)
            spacing: 14
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: "#FEBE3D"
                font.pixelSize: 13
                text: qsTr("SIN ACELERACIÓN 3D")
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "#EDF1F2"
                font.pixelSize: 19
                text: qsTr("En una máquina virtual sin aceleración, 3XOS arranca en " +
                           "modo ligero: sin transparencias, pero todo funciona igual.")
            }
        }
    }
}
