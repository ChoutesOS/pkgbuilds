// SPDX-License-Identifier: GPL-3.0-or-later
// The details of one part of the PC, as its tool prints them, in a box
// that scrolls, with Copy for someone who helps.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.choutes.settings

ContentDialog {
    id: dialog

    property var device
    property string module
    property string details
    property bool loading: false

    function show(module, title) {
        dialog.module = module
        dialog.title = title
        dialog.details = ""
        dialog.loading = true
        dialog.open()
        device.loadDetails(module)
    }

    width: Math.min(760, parent ? parent.width - 2 * Theme.s7 : 760)
    closeText: i18nc("@action:button", "Close")

    Connections {
        target: dialog.device
        function onDetailsLoaded(module, text) {
            if (module !== dialog.module)
                return
            dialog.details = text
            dialog.loading = false
        }
    }

    // Copy keeps the box open, so it sits over the text, not with Close
    Button {
        Layout.alignment: Qt.AlignRight
        text: copied.running ? i18nc("@action:button the text is on the clipboard", "Copied")
                             : i18nc("@action:button", "Copy")
        enabled: !dialog.loading && dialog.details !== ""
        onClicked: {
            dialog.device.copyToClipboard(dialog.details)
            copied.restart()
        }
        Timer { id: copied; interval: 2000 }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(440, dialog.parent ? dialog.parent.height - 260 : 440)
        radius: Theme.radiusControl
        color: Theme.inputActive
        border.width: 1
        border.color: Theme.strokeControl

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: Theme.s4
            clip: true
            contentWidth: Math.max(width, body.implicitWidth)
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            T.ScrollBar.vertical: ThinScrollBar {}
            T.ScrollBar.horizontal: ThinScrollBar {}
            TextEdit {
                id: body
                readOnly: true
                selectByMouse: true
                text: dialog.loading ? i18nc("@info", "Reading…")
                    : dialog.details !== "" ? dialog.details
                    : i18nc("@info", "Nothing could be read about this part.")
                font.family: "monospace"
                font.pointSize: 9
                color: dialog.loading ? Theme.textSecondary : Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.textOnAccent
            }
        }
    }
}
