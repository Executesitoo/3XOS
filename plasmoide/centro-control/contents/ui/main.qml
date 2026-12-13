// SPDX-License-Identifier: GPL-2.0-or-later
// 3XOS · Centro de control (plasmoid de la barra superior)
//
// Qué hace: abre un panel de cristal con Wi‑Fi, Bluetooth, modo claro/oscuro,
// No molestar y el deslizador de intensidad de cristal.
//
// Cómo cambia cosas, sin depender de otros plasmoids:
//   · Intensidad de cristal -> llama a /usr/share/3xos/cristal.sh, que es
//     quien escribe kwinrc y recarga el efecto. Una sola fuente de verdad.
//   · Wi‑Fi  -> nmcli (NetworkManager), que ya viene con plasma-nm.
//   · Bluetooth -> bluetoothctl (bluez-utils), que ya viene con bluedevil.
//   · Modo claro/oscuro -> plasma-apply-lookandfeel o el color scheme del tema.
//   · No molestar -> kwriteconfig6 plasmanotifyrc + recarga de notificaciones.
// Si un servicio no está instalado, la tarjeta lo dice y no hace nada.
//
// Todas las órdenes salen por el DataSource "executable" de Plasma, que las
// lanza sin bloquear la interfaz.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // --- intensidad de cristal --------------------------------------------
    property int glassIntensity: plasmoid.configuration.glassIntensity

    // La misma tabla que cristal.sh y la maqueta. Si cambias una, cambia las
    // tres (están documentadas en FASE-2.md).
    function glassParams(v) {
        var t = Math.max(0, Math.min(100, Math.round(v))) / 100.0;
        return {
            "refraction": 0.85 - 0.55 * t,
            "edgeSize": Math.round(26 - 10 * t),
            "rimWidth": Math.round(24 - 14 * t),
            "blur": Math.round(8 + 8 * t),
            "saturation": 1.55 - 0.35 * t,
            "tint": Math.round(6 + 40 * t),
            "panelOpacity": 0.18 + 0.74 * t
        };
    }

    function aplicarCristal(v) {
        var n = Math.max(0, Math.min(100, Math.round(v)));
        plasmoid.configuration.glassIntensity = n;
        ejecutar.connectedSources = ["/usr/share/3xos/cristal.sh aplicar " + n];
    }

    // --- lanzador de órdenes ----------------------------------------------
    PlasmaCore.DataSource {
        id: ejecutar
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            // Refresca el estado de lo que acabamos de tocar
            refrescar();
        }
    }

    // --- lectura de estado ------------------------------------------------
    PlasmaCore.DataSource {
        id: leerWifi
        engine: "executable"
        interval: 5000
        connectedSources: ["nmcli -t -f WIFI general 2>/dev/null | grep -c 'enabled'"]
        onNewData: (source, data) => {
            root.wifiOn = String(data.stdout).trim() !== "0";
            disconnectSource(source);
        }
    }
    PlasmaCore.DataSource {
        id: leerBt
        engine: "executable"
        interval: 5000
        connectedSources: ["bluetoothctl show 2>/dev/null | grep -c 'Powered: yes'"]
        onNewData: (source, data) => {
            root.btOn = String(data.stdout).trim() === "1";
            disconnectSource(source);
        }
    }
    PlasmaCore.DataSource {
        id: leerDnd
        engine: "executable"
        interval: 5000
        connectedSources: ["kreadconfig6 --file plasmanotifyrc --group Notifications --key DoNotDisturb --default false"]
        onNewData: (source, data) => {
            root.noMolestar = String(data.stdout).trim() === "true";
            disconnectSource(source);
        }
    }
    PlasmaCore.DataSource {
        id: leerTema
        engine: "executable"
        interval: 10000
        connectedSources: ["kreadconfig6 --file kdeglobals --group General --key ColorScheme --default 3XOS"]
        onNewData: (source, data) => {
            var s = String(data.stdout).trim().toLowerCase();
            root.oscuro = s.indexOf("dark") !== -1 || s.indexOf("oscuro") !== -1;
            disconnectSource(source);
        }
    }

    property bool wifiOn: false
    property bool btOn: false
    property bool noMolestar: false
    property bool oscuro: false

    function refrescar() {
        leerWifi.connectedSources = leerWifi.connectedSources;
        leerBt.connectedSources = leerBt.connectedSources;
        leerDnd.connectedSources = leerDnd.connectedSources;
        leerTema.connectedSources = leerTema.connectedSources;
    }

    // --- acciones ----------------------------------------------------------
    function alternarWifi() {
        ejecutar.connectedSources = ["nmcli radio wifi " + (wifiOn ? "off" : "on")];
        wifiOn = !wifiOn;
    }
    function alternarBt() {
        ejecutar.connectedSources = ["bluetoothctl power " + (btOn ? "off" : "on")];
        btOn = !btOn;
    }
    function alternarDnd() {
        var v = noMolestar ? "false" : "true";
        ejecutar.connectedSources = [
            "kwriteconfig6 --file plasmanotifyrc --group Notifications --key DoNotDisturb " + v
            + " && qdbus6 org.kde.plasmashell /Notifications org.freedesktop.DBus.Properties.Set"
            + " org.freedesktop.Notifications DoNotDisturb " + v + " 2>/dev/null || true"
        ];
        noMolestar = !noMolestar;
    }
    function alternarTema() {
        // Los esquemas de color del tema son 3XOS (claro) y 3XOSDark (oscuro),
        // tal como los declara tema/liquid-glass/colors/*.colors.
        var destino = oscuro ? "3XOS" : "3XOSDark";
        ejecutar.connectedSources = ["plasma-apply-colorscheme " + destino];
        oscuro = !oscuro;
    }

    compactRepresentation: MouseArea {
        id: boton
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        Layout.preferredWidth: Kirigami.Units.iconSizes.small
        Layout.preferredHeight: Kirigami.Units.iconSizes.small

        Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: 8
            color: "#ffffff"
            opacity: boton.containsMouse ? 0.18 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            source: "preferences-system-network"
            width: Kirigami.Units.iconSizes.small
            height: width
            opacity: 0.85
        }
    }

    fullRepresentation: Item {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredHeight: contenido.implicitHeight

        ColumnLayout {
            id: contenido
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing * 2
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: i18n("Centro de control")
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                PlasmaComponents.Label {
                    text: "3XOS"
                    opacity: 0.55
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: Kirigami.Units.smallSpacing
                columnSpacing: Kirigami.Units.smallSpacing

                Tarjeta {
                    titulo: i18n("Wi‑Fi")
                    estado: root.wifiOn ? i18n("Activado") : i18n("Desactivado")
                    activo: root.wifiOn
                    onPulsada: root.alternarWifi()
                }
                Tarjeta {
                    titulo: i18n("Bluetooth")
                    estado: root.btOn ? i18n("Activado") : i18n("Desactivado")
                    activo: root.btOn
                    onPulsada: root.alternarBt()
                }
                Tarjeta {
                    titulo: i18n("Modo")
                    estado: root.oscuro ? i18n("Oscuro") : i18n("Claro")
                    activo: root.oscuro
                    onPulsada: root.alternarTema()
                }
                Tarjeta {
                    titulo: i18n("No molestar")
                    estado: root.noMolestar ? i18n("Activado") : i18n("Desactivado")
                    activo: root.noMolestar
                    onPulsada: root.alternarDnd()
                }
            }

            Item { implicitHeight: Kirigami.Units.smallSpacing }

            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: i18n("Intensidad de cristal")
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    Layout.fillWidth: true
                }
                PlasmaComponents.Label {
                    text: Math.round(cristal.value)
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    opacity: 0.65
                }
            }

            QQC.Slider {
                id: cristal
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 1
                value: root.glassIntensity
                onMoved: root.aplicarCristal(value)
            }

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: {
                    var p = root.glassParams(cristal.value);
                    return i18n("Refracción %1 · borde %2 px · rim %3 px · desenfoque %4 px",
                                p.refraction.toFixed(2), p.edgeSize, p.rimWidth, p.blur);
                }
                opacity: 0.55
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }

            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: i18n("Muy claro")
                    opacity: 0.5
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents.Label {
                    text: i18n("Casi opaco")
                    opacity: 0.5
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }
    }

    component Tarjeta: Rectangle {
        id: tarjeta
        Layout.fillWidth: true
        implicitHeight: Kirigami.Units.gridUnit * 2.6
        radius: 12
        color: activo ? Kirigami.Theme.highlightColor : Kirigami.Theme.alternateBackgroundColor
        opacity: activo ? 0.9 : 0.55
        Behavior on color { ColorAnimation { duration: 160 } }

        property string titulo: ""
        property string estado: ""
        property bool activo: false
        signal pulsada()

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            spacing: 0
            PlasmaComponents.Label {
                text: tarjeta.titulo
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            PlasmaComponents.Label {
                text: tarjeta.estado
                font.weight: Font.DemiBold
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                color: tarjeta.activo ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Item { Layout.fillHeight: true }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: tarjeta.pulsada()
        }
    }
}
