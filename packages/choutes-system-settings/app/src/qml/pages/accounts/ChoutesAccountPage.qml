// SPDX-License-Identifier: GPL-3.0-or-later
// Accounts › ChoutesOS account. Signed out: what the account does and the
// buttons to sign in or create one (both open the browser; no password
// is ever typed here). Signed in: who you are, what the account changes
// on this PC, links to ChoutesOS backup and Your devices, and signing out.
// Only shown when ChoutesAccount.available (the hidden preview switch).
import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import org.choutes.settings
import org.choutes.account

PageScaffold {
    id: page

    property string failure: ""
    property bool syncedOnOpen: false

    crumbs: [{ text: i18nc("@title settings category", "Accounts"), target: "accounts" },
             { text: i18nc("@title settings page", "ChoutesOS account") }]

    Component.onCompleted: ChoutesAccount.refresh()

    Connections {
        target: ChoutesAccount
        function onStateChanged() {
            // Opening the page is a good moment to pick up other PCs' changes.
            if (ChoutesAccount.signedIn && !page.syncedOnOpen) {
                page.syncedOnOpen = true
                ChoutesAccount.syncNow()
            }
        }
        function onActionFailed(action, code) {
            if (action !== "SyncNow" && code !== "choose")
                page.failure = code
        }
    }

    AccountErrorBar {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        code: page.failure !== "" ? page.failure : ChoutesAccount.error
        onClosed: page.failure = ""
    }

    ChoutesAccountConnect {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
    }

    // Signed out

    Card {
        Layout.fillWidth: true
        visible: ChoutesAccount.loaded && !ChoutesAccount.signedIn && ChoutesAccount.stage === ""
        searchId: "sign-in"
        iconName: "org.choutes.settings-logo"
        iconFallback: "org.choutes.settings"
        title: i18nc("@label", "Sign in with a ChoutesOS account")
        description: i18nc("@info", "Your settings and apps on all your PCs. ChoutesOS works the same without one.")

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

    SectionHeader {
        visible: ChoutesAccount.loaded && !ChoutesAccount.signedIn
        text: i18nc("@title", "With a ChoutesOS account")
    }
    Card {
        Layout.fillWidth: true
        visible: ChoutesAccount.loaded && !ChoutesAccount.signedIn
        iconName: "preferences-desktop-theme-global"
        title: i18nc("@label", "Your settings follow you")
        description: i18nc("@info", "Theme, wallpaper, taskbar, language, accessibility and the rest of Settings, on every PC you sign in to.")
    }
    Card {
        Layout.fillWidth: true
        visible: ChoutesAccount.loaded && !ChoutesAccount.signedIn
        iconName: "org.choutes.store"
        iconFallback: "system-software-install"
        title: i18nc("@label", "Your apps in Software")
        description: i18nc("@info", "See what's installed on your other PCs and get it here in one click.")
    }
    Card {
        Layout.fillWidth: true
        visible: ChoutesAccount.loaded && !ChoutesAccount.signedIn
        iconName: "computer"
        title: i18nc("@label", "Your devices")
        description: i18nc("@info", "See your PCs in one list and sign out one you no longer have.")
    }

    // Signed in

    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s5
        visible: ChoutesAccount.signedIn
        spacing: Theme.s6

        PersonPicture {
            size: 72
            source: ChoutesAccount.picture
            name: ChoutesAccount.displayName
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.s1
            Text {
                Layout.fillWidth: true
                text: ChoutesAccount.displayName
                font: Theme.subtitle
                color: Theme.text
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: ChoutesAccount.email
                font: Theme.body
                color: Theme.textSecondary
                elide: Text.ElideRight
            }
            HyperlinkButton {
                font: Theme.captionStrong
                text: i18nc("@action:button opens account.choutes.com", "Manage your account")
                onClicked: Qt.openUrlExternally(ChoutesAccount.manageUrl)
            }
        }
    }

    SectionHeader {
        visible: ChoutesAccount.signedIn
        first: true
        text: i18nc("@title", "Your info")
    }
    ComboCard {
        id: modeCard
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        searchId: "picture-and-name"
        iconName: "org.choutes.settings-your-info"
        iconFallback: "user-identity"
        title: i18nc("@label", "Use my account's picture and name on this PC")
        description: i18nc("@info", "Shown on the lock screen and in Start. Your sign-in name doesn't change.")
        textRole: "text"
        valueRole: "value"
        model: [
            { value: "both", text: i18nc("@item", "Picture and name") },
            { value: "picture", text: i18nc("@item", "Picture only") },
            { value: "name", text: i18nc("@item", "Name only") },
            { value: "none", text: i18nc("@item", "Neither") }
        ]
        currentIndex: Math.max(0, indexOfValue(ChoutesAccount.profileMode))
        onActivated: (index) => ChoutesAccount.setProfileMode(model[index].value)
    }
    ButtonCard {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        searchId: "account-name"
        iconName: "edit-rename"
        title: i18nc("@label", "Name")
        description: ChoutesAccount.displayName
        buttonText: i18nc("@action:button", "Change")
        onButtonClicked: {
            nameField.text = ChoutesAccount.displayName
            nameDialog.open()
        }
    }
    ButtonCard {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        searchId: "account-picture"
        iconName: "camera-photo"
        title: i18nc("@label", "Picture")
        description: i18nc("@info", "Your other devices get it too")
        buttonText: i18nc("@action:button", "Choose a picture")
        onButtonClicked: pictureDialog.open()
    }

    SectionHeader {
        visible: ChoutesAccount.signedIn
        text: i18nc("@title", "Settings and devices")
    }
    NavCard {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        searchId: "choutes-backup"
        iconName: "org.choutes.settings-backup"
        iconFallback: "folder-sync"
        title: i18nc("@title settings page", "ChoutesOS backup")
        description: i18nc("@info", "Choose what syncs and remember your apps")
        target: "accounts/choutes-backup"
    }
    NavCard {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        searchId: "your-devices"
        iconName: "computer"
        title: i18nc("@title settings page", "Your devices")
        description: i18nc("@info", "The PCs signed in to your account")
        target: "accounts/your-devices"
    }

    SectionHeader {
        visible: ChoutesAccount.signedIn
        text: i18nc("@title", "Sign-in")
    }
    ButtonCard {
        Layout.fillWidth: true
        visible: ChoutesAccount.signedIn
        searchId: "sign-out"
        iconName: "system-log-out"
        title: i18nc("@label", "Sign out on this PC")
        description: i18nc("@info", "Your settings stay on this PC and stop syncing.")
        buttonText: i18nc("@action:button", "Sign out")
        onButtonClicked: signOutDialog.open()
    }

    ContentDialog {
        id: nameDialog
        title: i18nc("@title:window", "Change your name")
        primaryText: i18nc("@action:button", "Save")
        primaryEnabled: nameField.text.trim().length > 0 && nameField.text.trim().length <= 64
        onAccepted: ChoutesAccount.setDisplayName(nameField.text)

        TextField {
            id: nameField
            Layout.fillWidth: true
            maximumLength: 64
            Accessible.name: i18nc("@label", "Name")
        }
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

    FileDialog {
        id: pictureDialog
        title: i18nc("@title:window", "Choose a picture")
        fileMode: FileDialog.OpenFile
        nameFilters: [i18nc("@item file type", "Pictures (*.jpg *.jpeg *.png *.webp)")]
        onAccepted: ChoutesAccount.uploadPicture(selectedFile)
    }
}
