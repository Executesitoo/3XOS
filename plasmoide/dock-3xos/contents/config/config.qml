// 3XOS · configuración del dock
import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Dock")
        icon: "preferences-desktop"
        source: "configGeneral.qml"
    }
}
