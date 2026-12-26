// SPDX-License-Identifier: GPL-3.0-or-later
// Updates › Update channel: Stable (the default, the updates ChoutesOS
// tested) or Beta (newer ChoutesOS updates before they are tested). The tool
// update-channel switches the ChoutesOS mirror list. Going back to Stable
// downgrades nothing. Beta is chosen only after its risks are accepted in
// a dialog, which also thanks the tester.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings page", "Updates"), target: "update" },
             { text: i18nc("@title settings page", "Update channel") }]

    readonly property var status: typeof updates !== "undefined" ? updates : null
    readonly property string channel: status ? status.channel : "stable"
    property string failure: ""
    property bool leaving: false

    function choose(name) {
        if (!page.status || name === page.channel)
            return
        if (name === "beta") {
            betaDialog.open()
            return
        }
        switchTo(name)
    }

    function switchTo(name) {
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
        message: i18nc("@info", "This PC gets ChoutesOS updates before they are tested. Something may not work right. Thank you for testing, and for telling us about the problems you find.")
    }

    InfoBar {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        open: page.failure !== ""
        severity: "error"
        title: i18nc("@info", "The channel wasn't changed")
        message: page.failure === "cancelled" ? i18nc("@info", "The password wasn't entered. Try again.")
                                              : i18nc("@info", "ChoutesOS couldn't change the channel. Try again later.")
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

    ContentDialog {
        id: betaDialog
        title: i18nc("@title:window", "Join the Beta channel?")
        primaryText: i18nc("@action:button", "Accept and join Beta")
        closeText: i18nc("@action:button", "Stay on Stable")
        primaryEnabled: accept.checked
        onOpened: accept.checked = false
        onAccepted: page.switchTo("beta")

        Text {
            Layout.fillWidth: true
            Layout.preferredWidth: 480
            wrapMode: Text.WordWrap
            font: Theme.body
            color: Theme.text
            text: i18nc("@info", "Beta gets new ChoutesOS updates before they are tested. Know the risks first:")
        }
        Text {
            Layout.fillWidth: true
            Layout.topMargin: Theme.s3
            wrapMode: Text.WordWrap
            font: Theme.body
            color: Theme.textSecondary
            text: i18nc("@info a list, one risk per line",
                        "• An app or a setting may stop working for a while.\n"
                        + "• An update may need another update soon after to fix it.\n"
                        + "• In rare cases ChoutesOS may not start; a restore point can take it back.\n"
                        + "• Back up the files you can't lose.")
        }
        Text {
            Layout.fillWidth: true
            Layout.topMargin: Theme.s3
            wrapMode: Text.WordWrap
            font: Theme.body
            color: Theme.text
            text: i18nc("@info", "Thank you for helping to test ChoutesOS. When something goes wrong, please report it so it is fixed before it reaches everyone.")
        }
        NetworkCheckBox {
            id: accept
            Layout.topMargin: Theme.s4
            text: i18nc("@option:check", "I understand the risks and want Beta updates")
        }
    }

    Connections {
        target: page.status
        function onChannelFailed(reason) {
            page.leaving = false
            page.failure = reason
        }
    }
}
