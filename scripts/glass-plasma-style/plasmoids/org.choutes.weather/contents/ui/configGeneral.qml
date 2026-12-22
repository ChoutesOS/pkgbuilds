import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_city: city.text
    property alias cfg_unit: unit.currentIndex

    Kirigami.FormLayout {
        QQC2.TextField {
            id: city
            Kirigami.FormData.label: i18n("City:")
            placeholderText: i18n("The city of your time zone")
        }
        QQC2.ComboBox {
            id: unit
            Kirigami.FormData.label: i18n("Temperature:")
            model: [i18n("By your region"), i18n("Celsius"), i18n("Fahrenheit")]
        }
    }
}
