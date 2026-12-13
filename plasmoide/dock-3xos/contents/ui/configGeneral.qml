// 3XOS · página de configuración del dock
import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    QQC.Slider {
        Kirigami.FormData.label: i18n("Tamaño de los iconos")
        from: 32
        to: 80
        stepSize: 4
        value: cfg_iconSize
        onValueChanged: cfg_iconSize = value
    }
    QQC.CheckBox {
        Kirigami.FormData.label: i18n("Ampliación al pasar el ratón")
        checked: cfg_magnification
        onToggled: cfg_magnification = checked
    }
    QQC.Slider {
        Kirigami.FormData.label: i18n("Cuánto crece")
        enabled: cfg_magnification
        from: 1.1
        to: 2.2
        stepSize: 0.05
        value: cfg_magnificationScale
        onValueChanged: cfg_magnificationScale = value
    }
    QQC.SpinBox {
        Kirigami.FormData.label: i18n("Iconos a cada lado afectados")
        enabled: cfg_magnification
        from: 1
        to: 4
        value: cfg_magnificationRadius
        onValueChanged: cfg_magnificationRadius = value
    }
    QQC.CheckBox {
        Kirigami.FormData.label: i18n("Botar al abrir una app")
        checked: cfg_bounceOnLaunch
        onToggled: cfg_bounceOnLaunch = checked
    }
}
