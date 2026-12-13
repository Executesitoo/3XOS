// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · Dock (plasmoid propio)
//
// Lo que Plasma no trae y aquí sí está:
//   · Ampliación al pasar el ratón, con caída suave a los lados (como el
//     dock de macOS): el icono bajo el cursor crece a `magnificationScale` y
//     los vecinos, hasta `magnificationRadius` a cada lado, crecen menos.
//   · Puntos de app abierta bajo el icono.
//   · Cristal: el fondo lo pinta el tema del panel (panel-background.svg) y,
//     si está instalado, el efecto Glass; este plasmoid no dibuja fondo.
//
// Ventanas abiertas: TasksModel de libtaskmanager (el modelo oficial de
// Plasma), agrupado por app, que da AppId, cantidad de ventanas y estado.

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    property int tamIcono: plasmoid.configuration.iconSize
    property bool ampliar: plasmoid.configuration.magnification
    property real escala: plasmoid.configuration.magnificationScale
    property int radio: plasmoid.configuration.magnificationRadius

    // Índice del icono bajo el cursor (-1 = ninguno). Todas las celdas lo
    // leen para calcular su factor de escala.
    property int indiceCursor: -1

    // Lanzadores fijos. "preferred://browser" lo resuelve el sistema (en
    // 3XOS, EXPLOR cuando esté instalado).
    property var lanzadores: [
        "applications:org.kde.dolphin.desktop",
        "preferred://browser",
        "applications:org.kde.konsole.desktop",
        "applications:org.kde.kate.desktop",
        "applications:systemsettings.desktop",
        "applications:org.kde.discover.desktop"
    ]

    TaskManager.TasksModel {
        id: tareas
        filterByScreen: true
        groupMode: TaskManager.TasksModel.GroupByVirtualDesktop
        sortMode: TaskManager.TasksModel.SortDisabled
        virtualDesktop: "-1"
        activity: ""
    }

    // ¿Hay ventanas de esta app? Se compara el id de escritorio del lanzador
    // con el AppId de las ventanas.
    function ventanasDe(entrada) {
        var clave = idApp(entrada).toLowerCase()
        var n = 0
        for (var i = 0; i < tareas.count; i++) {
            var w = tareas.item(i)
            if (w && String(w.AppId).toLowerCase().indexOf(clave) !== -1) n++
        }
        return n
    }

    function idApp(entrada) {
        if (entrada === "preferred://browser") return "explor"
        return entrada.replace("applications:", "").replace(".desktop", "").split(".").pop()
    }

    function iconoDe(entrada) {
        var id = idApp(entrada)
        switch (id) {
        case "dolphin": return "3xos-dolphin"
        case "konsole": return "3xos-konsole"
        case "kate": return "3xos-kate"
        case "systemsettings": return "3xos-systemsettings"
        case "discover": return "3xos-discover"
        case "explor": return "3xos-explor"
        }
        return id
    }

    function lanzar(entrada) {
        if (entrada.indexOf("preferred://") === 0) {
            // El navegador por defecto lo resuelve xdg-open (EXPLOR en 3XOS)
            lanzarOrden.connectedSources = ["xdg-open 'about:blank'"]
        } else {
            lanzarOrden.connectedSources = ["kioclient6 exec " + entrada]
        }
    }

    P5Support.DataSource {
        id: lanzarOrden
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    compactRepresentation: Item {
        Layout.preferredWidth: 0
        Layout.preferredHeight: 0
    }

    fullRepresentation: Item {
        id: contenedor
        implicitWidth: fila.implicitWidth + Kirigami.Units.smallSpacing * 2
        implicitHeight: Math.ceil(tamIcono * escala) + Kirigami.Units.smallSpacing * 2

        Row {
            id: fila
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: root.lanzadores

                delegate: Item {
                    id: celda
                    required property int index
                    required property var modelData

                    readonly property int distancia: root.indiceCursor < 0
                        ? 99 : Math.abs(root.indiceCursor - index)
                    // Ventanas de esta app (para el punto). Va en la celda, no
                    // dentro del Rectangle: un elemento no puede referirse a sí
                    // mismo por su propiedad sin crear un enlace circular.
                    readonly property bool abierta: root.ventanasDe(celda.modelData) > 0

                    readonly property real factor: !root.ampliar ? 1
                        : distancia === 0 ? root.escala
                        : distancia === 1 ? 1 + (root.escala - 1) * 0.55
                        : distancia === 2 ? 1 + (root.escala - 1) * 0.22
                        : 1

                    width: root.tamIcono * factor
                    height: width
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on width {
                        NumberAnimation { duration: 110; easing.type: Easing.OutQuad }
                    }

                    Kirigami.Icon {
                        anchors.fill: parent
                        anchors.margins: parent.width * 0.04
                        source: root.iconoDe(celda.modelData)
                        smooth: true
                    }

                    // Punto de app abierta
                    Rectangle {
                        visible: abierta
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -3
                        width: 4
                        height: 4
                        radius: 2
                        color: Kirigami.Theme.textColor
                        opacity: 0.8
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.lanzar(celda.modelData)
                        onEntered: root.indiceCursor = celda.index
                        onExited: if (root.indiceCursor === celda.index) root.indiceCursor = -1
                    }
                }
            }
        }
    }
}
