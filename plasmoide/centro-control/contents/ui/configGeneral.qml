// 3XOS · página de configuración del Centro de control
import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Kirigami.FormLayout {
    id: page

    property alias cfg_glassIntensity: intensidad.value

    QQC.Slider {
        id: intensidad
        Kirigami.FormData.label: i18n("Intensidad de cristal")
        from: 0
        to: 100
        stepSize: 1
        value: 45
    }
    QQC.Label {
        text: i18n("0 = cristal muy claro · 100 = casi opaco. Se aplica a la barra, el dock, los menús y las ventanas.")
        wrapMode: Text.WordWrap
        opacity: 0.7
        font.pointSize: Kirigami.Theme.smallFont.pointSize
    }
}
