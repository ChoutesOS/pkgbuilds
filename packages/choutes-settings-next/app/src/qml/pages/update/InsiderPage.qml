// SPDX-License-Identifier: GPL-3.0-or-later
// ChoutesOS Update › Update channel: Stable (the default, the updates ChoutesOS
// tested) or Beta (newer ChoutesOS updates before they are tested). The tool
// update-channel switches the ChoutesOS mirror list. Going back to Stable
// downgrades nothing.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings page", "ChoutesOS Update"), target: "update" },
             { text: i18nc("@title settings page", "Update channel") }]

    readonly property var status: typeof updates !== "undefined" ? updates : null
    readonly property string channel: status ? status.channel : "stable"
    property string failure: ""
    property bool leaving: false

    function choose(name) {
        if (!page.status || name === page.channel)
            return
        page.failure = ""
        page.leaving = name === "stable"
        page.status.setChannel(name)
    }

    Text {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        wrapMode: Text.WordWrap
        font: Theme.body
        color: Theme.textSecondary
        text: i18nc("@info", "Choose which ChoutesOS updates this PC gets. You can change it at any time.")
    }

    InfoBar {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        open: page.channel === "beta"
        closable: false
        severity: "warning"
        title: i18nc("@info", "You're on Beta")
        message: i18nc("@info", "This PC gets ChoutesOS updates before they are tested. Something may not work right.")
    }

    InfoBar {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        open: page.failure !== ""
        severity: "error"
        title: i18nc("@info", "The channel wasn't changed")
        message: page.failure === "cancelled" ? i18nc("@info", "The password wasn't entered. Try again.")
                                              : i18nc("@info", "ChoutesOS Update couldn't change the channel. Try again later.")
        onClosed: page.failure = ""
    }

    InfoBar {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        open: page.leaving && page.channel === "stable" && !(page.status && page.status.channelBusy)
        severity: "success"
        title: i18nc("@info", "You're back on Stable")
        message: i18nc("@info", "Nothing is taken away: the newer versions you got stay until Stable catches up, then they update from Stable as usual.")
        onClosed: page.leaving = false
    }

    SectionHeader { text: i18nc("@title:group", "Update channel"); first: true }

    RadioCard {
        Layout.fillWidth: true
        searchId: "channel-stable"
        title: i18nc("@title update channel", "Stable")
        description: i18nc("@info", "Updates ChoutesOS has tested. Recommended for every day.")
        enabled: page.status !== null && !page.status.channelBusy
        checked: page.channel === "stable"
        onClicked: { page.choose("stable"); checked = Qt.binding(() => page.channel === "stable") }
    }
    RadioCard {
        Layout.fillWidth: true
        searchId: "channel-beta"
        title: i18nc("@title update channel", "Beta")
        description: i18nc("@info", "New ChoutesOS updates as soon as they're made, before they are tested. Things can break.")
        enabled: page.status !== null && !page.status.channelBusy
        checked: page.channel === "beta"
        onClicked: { page.choose("beta"); checked = Qt.binding(() => page.channel === "beta") }
    }

    Connections {
        target: page.status
        function onChannelFailed(reason) {
            page.leaving = false
            page.failure = reason
        }
    }
}
