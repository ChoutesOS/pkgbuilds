// SPDX-License-Identifier: GPL-3.0-or-later
// The settings of the ChoutesOS lively wallpaper: the video or GIF, how it fills the screen, and
// when it rests.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    property url cfg_Source
    property url cfg_Still
    property int cfg_FillMode
    property alias cfg_PauseCovered: covered.checked
    property alias cfg_PauseOnBattery: battery.checked
    property alias cfg_MaxFps: fps.value

    RowLayout {
        Kirigami.FormData.label: i18nd("plasma_wallpaper_org.kde.image", "Video or GIF:")
        QQC2.TextField {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 16
            readOnly: true
            text: String(page.cfg_Source).replace(/^file:\/\//, "")
            placeholderText: "MP4, WebM, GIF"
        }
        QQC2.Button {
            icon.name: "document-open"
            text: i18nd("plasma_wallpaper_org.kde.image", "Open…")
            onClicked: picker.open()
        }
    }
    QQC2.ComboBox {
        Kirigami.FormData.label: i18nd("plasma_wallpaper_org.kde.image", "Positioning:")
        textRole: "text"
        valueRole: "value"
        model: [
            { text: i18nd("plasma_wallpaper_org.kde.image", "Scaled and Cropped"), value: Image.PreserveAspectCrop },
            { text: i18nd("plasma_wallpaper_org.kde.image", "Scaled, Keep Proportions"), value: Image.PreserveAspectFit },
            { text: i18nd("plasma_wallpaper_org.kde.image", "Scaled"), value: Image.Stretch }
        ]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_FillMode))
        onActivated: page.cfg_FillMode = currentValue
    }
    QQC2.CheckBox {
        id: covered
        text: "Rest while a full window covers the screen"
    }
    QQC2.CheckBox {
        id: battery
        text: "Rest on battery"
    }
    QQC2.SpinBox {
        id: fps
        Kirigami.FormData.label: "GIF frames a second, at most:"
        from: 1
        to: 60
    }

    FileDialog {
        id: picker
        title: "Video or GIF"
        nameFilters: ["Videos and GIFs (*.mp4 *.webm *.mkv *.mov *.gif)"]
        onAccepted: {
            page.cfg_Source = selectedFile
            page.cfg_Still = ""
        }
    }
}
