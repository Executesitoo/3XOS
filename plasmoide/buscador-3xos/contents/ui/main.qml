// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · Buscador (Meta+Espacio)
//
// Panel de cristal centrado arriba con un campo de búsqueda que usa los
// runners de KRunner (apps, archivos, ajustes, calculadora, unidades…).
// Enter lanza el primer resultado; flechas para moverse; Esc cierra.
//
// Aviso importante (leer antes de depurar): KRunner NO publica un módulo QML
// público. Lo que existe es `org.kde.krunner.private.view`, que Plasma
// considera API privada y que puede cambiar entre versiones. Por eso:
//   · el atajo Meta+Espacio del sistema lanza `krunner --replace`, la ventana
//     de KRunner de siempre, que siempre funciona;
//   · este plasmoid es la versión integrada en el escritorio, y si el import
//     privado falla en tu Plasma, el resultado es que el widget no carga: en
//     ese caso queda KRunner. Los dos leen los mismos runners.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.krunner.private.view as KRunner

PlasmoidItem {
    id: root

    property int maxResultados: plasmoid.configuration.maxResults
    property int seleccionado: 0
    property int filaSeleccionada: 0

    // Modelo de resultados. `results` es un ResultsModel de KRunner; se le
    // pasa la consulta y expone `modelForRow(i)` por runner.
    KRunner.ResultsModel {
        id: runners
        query: campo.text
        singleRunner: ""
        onQueryChanged: root.seleccionado = 0
    }

    // Los resultados se pintan con el QAbstractListModel de cada runner, que
    // es un modelo de Qt de verdad. Un ListView por runner es la forma
    // correcta: convertir a un array JS perdería roles (icono, categoría…).
    property var filas: {
        var out = []
        for (var i = 0; i < runners.count; i++) {
            if (runners.modelForRow(i).count > 0) out.push(i)
        }
        return out
    }

    function ejecutar(fila, indice) {
        var m = runners.modelForRow(fila)
        if (!m) return
        m.trigger(indice, "", "")
        cerrar()
    }

    function cerrar() {
        campo.text = ""
        root.expanded = false
    }

    compactRepresentation: Item {
        Layout.preferredWidth: 0
        Layout.preferredHeight: 0
    }

    fullRepresentation: Item {
        id: panel
        implicitWidth: Kirigami.Units.gridUnit * 32
        implicitHeight: columna.implicitHeight + Kirigami.Units.largeSpacing * 2

        // Fondo de cristal del buscador (el efecto Glass lo refracta si está)
        Rectangle {
            anchors.fill: parent
            radius: 18
            color: Kirigami.Theme.backgroundColor
            opacity: 0.82
            border.color: Qt.rgba(1, 1, 1, 0.35)
            border.width: 1
        }

        ColumnLayout {
            id: columna
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                Kirigami.Icon {
                    source: "system-search"
                    implicitWidth: 22
                    implicitHeight: 22
                    opacity: 0.7
                }
                QQC.TextField {
                    id: campo
                    Layout.fillWidth: true
                    placeholderText: i18n("Buscar apps, archivos, ajustes…")
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.2
                    background: Item {}          // sin caja: el cristal es el fondo
                    Keys.onDownPressed: root.seleccionado++
                    Keys.onUpPressed: root.seleccionado = Math.max(root.seleccionado - 1, 0)
                    Keys.onReturnPressed: root.ejecutar(root.filaSeleccionada, root.seleccionado)
                    Keys.onEscapePressed: root.cerrar()
                    Component.onCompleted: forceActiveFocus()
                }
                PlasmaComponents.Label {
                    text: "esc"
                    opacity: 0.45
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }

            Kirigami.Separator { Layout.fillWidth: true; visible: root.filas.length > 0 }

            // Un ListView por runner: apps, archivos, calculadora…
            ColumnLayout {
                id: lista
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    id: repFilas
                    model: root.filas

                    delegate: ColumnLayout {
                        id: grupo
                        required property int index
                        required property var modelData   // número de fila del runner

                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: runners.modelForRow(grupo.modelData)

                            delegate: Rectangle {
                                id: fila
                                required property int index
                                required property var model

                                Layout.fillWidth: true
                                height: Kirigami.Units.gridUnit * 2.2
                                radius: 10
                                color: (root.filaSeleccionada === grupo.modelData
                                        && root.seleccionado === fila.index)
                                       ? Kirigami.Theme.highlightColor : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: Kirigami.Units.smallSpacing
                                    spacing: Kirigami.Units.smallSpacing
                                    Kirigami.Icon {
                                        source: fila.model.decoration || "application-x-executable"
                                        implicitWidth: Kirigami.Units.iconSizes.smallMedium
                                        implicitHeight: implicitWidth
                                    }
                                    PlasmaComponents.Label {
                                        text: fila.model.display || ""
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.ejecutar(grupo.modelData, fila.index)
                                }
                            }
                        }
                    }
                }
            }

            PlasmaComponents.Label {
                visible: root.filas.length === 0 && campo.text.length > 0
                text: i18n("Sin resultados para «%1»", campo.text)
                opacity: 0.55
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }
    }
}
