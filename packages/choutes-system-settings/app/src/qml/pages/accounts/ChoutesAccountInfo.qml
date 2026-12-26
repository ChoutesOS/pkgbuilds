// SPDX-License-Identifier: GPL-3.0-or-later
// The ChoutesOS account on Accounts › Your info, where Windows puts the
// Microsoft account: on a local account, the way to sign in with one
// instead; signed in, the account, a link to manage it online and the
// way back to a local account. Loaded only when the account is there.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings
import org.choutes.account

ColumnLayout {
    id: info

    spacing: Theme.s1

    property string failure: ""

    Connections {
        target: ChoutesAccount
        function onActionFailed(action, code) {
            if (action !== "SyncNow" && code !== "choose")
                info.failure = code
        }
    }

    AccountErrorBar {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        code: info.failure !== "" ? info.failure
            : (ChoutesAccount.error !== "choose" ? ChoutesAccount.error : "")
        onClosed: info.failure = ""
    }

    ChoutesAccountConnect {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
    }

    Card {
        Layout.fillWidth: true
        visible: ChoutesAccount.loaded && !ChoutesAccount.signedIn && ChoutesAccount.stage === ""
        iconName: "org.choutes.settings-logo"
        iconFallback: "org.choutes.settings"
        title: i18nc("@label", "Sign in with a ChoutesOS account instead")
        description: i18nc("@info", "Your settings and picture on every PC you use. This account and your files stay as they are.")
        Row {
            spacing: Theme.s3
            Button {
                text: i18nc("@action:button", "Create account")
                onClicked: ChoutesAccount.signIn(true)
            }
            Button {
                accent: true
                text: i18nc("@action:button", "Sign in")
                onClicked: ChoutesAccount.signIn(false)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        iconName: "org.choutes.settings-logo"
        iconFallback: "org.choutes.settings"
        title: i18nc("@label", "ChoutesOS account")
        description: ChoutesAccount.email
        Button {
            text: i18nc("@action:button", "Manage your account")
            onClicked: Qt.openUrlExternally(ChoutesAccount.manageUrl)
        }
    }
    NavCard {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        iconName: "org.choutes.settings-backup"
        iconFallback: "folder-sync"
        title: i18nc("@title settings page", "ChoutesOS backup")
        description: ChoutesAccount.lastSync !== ""
            ? i18nc("@info %1 is a date and time", "Last synced %1", new Date(ChoutesAccount.lastSync).toLocaleString(Qt.locale(), Locale.ShortFormat))
            : i18nc("@info", "Choose what syncs and remember your apps")
        target: "accounts/choutes-backup"
    }
    ButtonCard {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        iconName: "system-log-out"
        title: i18nc("@label", "Stop using this account on this PC")
        description: i18nc("@info", "Sign in with this PC's account only. Your settings and files stay here.")
        buttonText: i18nc("@action:button", "Sign out")
        onButtonClicked: signOutDialog.open()
    }

    ContentDialog {
        id: signOutDialog
        title: i18nc("@title:window", "Sign out of your ChoutesOS account?")
        text: i18nc("@info", "Your settings stay on this PC and stop syncing. You can keep the picture and name your account gave this PC, or put back the ones it had before.")
        primaryText: i18nc("@action:button", "Sign out")
        secondaryText: i18nc("@action:button", "Put them back and sign out")
        onAccepted: ChoutesAccount.signOut(false)
        onSecondaryClicked: ChoutesAccount.signOut(true)
    }
}
