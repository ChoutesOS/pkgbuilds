// SPDX-License-Identifier: GPL-3.0-or-later
// "Allow through the firewall": a known app, or a port of your own,
// that other computers may then connect to.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

ContentDialog {
    id: dialog

    // [[port, protocol], ...]
    signal allowRequested(var ports)

    // the apps people most often open the firewall for
    readonly property var presets: [
        { name: i18nc("@item:inlistbox", "KDE Connect (phone link)"), ports: [["1714:1764", "both"]] },
        { name: i18nc("@item:inlistbox", "LocalSend (send files nearby)"), ports: [["53317", "both"]] },
        { name: i18nc("@item:inlistbox", "Steam Remote Play"), ports: [["27031:27036", "udp"], ["27036:27037", "tcp"]] },
        { name: i18nc("@item:inlistbox", "SSH (remote terminal)"), ports: [["22", "tcp"]] },
        { name: i18nc("@item:inlistbox", "A port I choose"), ports: [] }
    ]
    readonly property bool custom: what.currentIndex === presets.length - 1
    readonly property bool portValid: {
        const m = /^(\d{1,5})(?::(\d{1,5}))?$/.exec(portField.text.trim())
        if (!m)
            return false
        const a = parseInt(m[1]), b = m[2] !== undefined ? parseInt(m[2]) : a
        return a >= 1 && b <= 65535 && a <= b
    }

    title: i18nc("@title:window", "Allow through the firewall")
    primaryText: i18nc("@action:button", "Allow")
    primaryEnabled: !custom || portValid
    closeText: i18nc("@action:button", "Cancel")

    onAboutToShow: { what.currentIndex = 0; portField.text = ""; protocol.currentIndex = 2 }
    onAccepted: allowRequested(custom ? [[portField.text.trim(), ["tcp", "udp", "both"][protocol.currentIndex]]]
                                      : presets[what.currentIndex].ports)

    Text {
        Layout.fillWidth: true
        text: i18nc("@info", "Other computers on the network can then start a connection to this PC for it.")
        font: Theme.body
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }
    ComboBox {
        id: what
        Layout.fillWidth: true
        model: dialog.presets.map((p) => p.name)
        Accessible.name: i18nc("@label", "What to allow")
    }
    RowLayout {
        visible: dialog.custom
        Layout.fillWidth: true
        spacing: Theme.s3
        TextField {
            id: portField
            Layout.fillWidth: true
            placeholderText: i18nc("@info:placeholder", "Port, like 8080 or 6000:6010")
            Accessible.name: i18nc("@label", "Port")
        }
        ComboBox {
            id: protocol
            model: [i18nc("@item:inlistbox", "TCP"), i18nc("@item:inlistbox", "UDP"), i18nc("@item:inlistbox", "TCP and UDP")]
            Accessible.name: i18nc("@label", "Protocol")
        }
    }
}
