// SPDX-License-Identifier: GPL-3.0-or-later
// "About ChoutesOS": the short version box (the one a "winver" asks
// for), in both looks: the logo, the name, the version, edition and
// kernel, and who makes it. ChoutesOS's own art and words only.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.choutes.settings

ContentDialog {
    id: dialog

    // a DeviceInfo
    property var device: null

    title: i18nc("@title:window", "About ChoutesOS")
    closeText: i18nc("@action:button", "OK")

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredWidth: 440
        spacing: Theme.s5
        Kirigami.Icon {
            objectName: "aboutChoutesLogo"
            Layout.preferredWidth: 56
            Layout.preferredHeight: 56
            Layout.alignment: Qt.AlignTop
            // the ChoutesOS logo (Settings ships it as org.choutes.settings-logo)
            source: "org.choutes.settings-logo"
            fallback: "start-here"
        }
        Text {
            objectName: "aboutChoutesName"
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: "ChoutesOS"
            font: Theme.title
            color: Theme.text
        }
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: Theme.s4
        Layout.bottomMargin: Theme.s4
        implicitHeight: 1
        color: Theme.strokeSurface
    }
    Repeater {
        model: [
            dialog.device && dialog.device.version !== ""
                ? i18nc("@info %1 version", "Version %1", dialog.device.version) : "",
            dialog.device && dialog.device.edition !== "" ? dialog.device.edition : "",
            dialog.device && dialog.device.kernelRelease !== ""
                ? i18nc("@info %1 kernel release", "Kernel %1", dialog.device.kernelRelease) : "",
            i18nc("@info", "Made by the ChoutesOS contributors and the free software community."),
            i18nc("@info", "ChoutesOS is free software: no activation and no product key.")
        ]
        delegate: Text {
            required property string modelData
            required property int index
            objectName: "aboutChoutesLine" + index
            visible: modelData !== ""
            Layout.fillWidth: true
            Layout.preferredWidth: 440
            Layout.bottomMargin: Theme.s2
            font: Theme.body
            color: index < 3 ? Theme.text : Theme.textSecondary
            wrapMode: Text.Wrap
            text: modelData
        }
    }
}
