// 3XOS · configuración del Centro de control (aparece en "Configurar widget")
import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Cristal")
        icon: "preferences-desktop-theme"
        source: "configGeneral.qml"
    }
}
