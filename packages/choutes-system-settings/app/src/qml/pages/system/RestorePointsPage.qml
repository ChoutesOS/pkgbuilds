// SPDX-License-Identifier: GPL-3.0-or-later
// System > Restore points: the moments the system can go back to (ChoutesOS
// makes one before every update or installation), making one now, going
// back to one at the next restart, and deleting one. Your files never
// change. Reading the list asks for the administrator's password.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "System"), target: "system" },
             { text: i18nc("@title settings page", "Restore points") }]

    Recovery { id: recovery }
    Component.onCompleted: recovery.refresh()

    property int deleting: -1
    property string deletingTitle: ""

    InfoBar {
        Layout.fillWidth: true
        open: !recovery.goBackAvailable
        severity: "informational"
        closable: false
        title: i18nc("@title", "Restore points aren't available")
        message: i18nc("@info", "This PC wasn't installed with restore points turned on.")
    }
    InfoBar {
        Layout.fillWidth: true
        open: recovery.createState === "done"
        severity: "success"
        title: i18nc("@info", "Restore point made")
        onClosed: recovery.resetCreate()
    }
    InfoBar {
        Layout.fillWidth: true
        open: recovery.createState === "error" || recovery.goBackState === "error" || recovery.snapshotsState === "error"
        severity: "error"
        title: i18nc("@info", "That didn't work")
        message: i18nc("@info", "Try again in a moment.")
    }

    ButtonCard {
        Layout.fillWidth: true
        visible: recovery.goBackAvailable
        searchId: "create-restore-point"
        iconName: "org.choutes.settings-update-history"
        iconFallback: "document-save"
        title: i18nc("@label", "Create a restore point")
        description: i18nc("@info", "Save the system as it is now, before you change something big.")
        buttonText: recovery.createState === "working" ? i18nc("@action:button", "Creating…") : i18nc("@action:button", "Create")
        enabled: !recovery.busy && recovery.createState !== "working"
        onButtonClicked: {
            pointName.text = ""
            naming.open()
        }
    }

    SectionHeader {
        visible: recovery.goBackAvailable
        text: i18nc("@title:group", "Restore points on this PC")
    }
    ButtonCard {
        Layout.fillWidth: true
        visible: recovery.goBackAvailable && recovery.snapshotsState !== "ready"
        searchId: "restore-points-list"
        iconName: "view-list-details"
        iconFallback: "view-list-text"
        title: recovery.snapshotsState === "loading" ? i18nc("@info", "Looking for restore points…")
                                                     : i18nc("@label", "Show the restore points")
        description: i18nc("@info", "Asks for your password")
        buttonText: i18nc("@action:button", "Show")
        enabled: recovery.snapshotsState !== "loading"
        onButtonClicked: recovery.loadSnapshots()
    }
    Text {
        Layout.fillWidth: true
        visible: recovery.snapshotsState === "ready" && recovery.snapshots.length === 0
        text: i18nc("@info", "There are no restore points yet. ChoutesOS makes one each time it installs updates or apps.")
        font: Theme.body
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }
    Repeater {
        model: recovery.snapshotsState === "ready" ? recovery.snapshots : []
        delegate: Card {
            required property var modelData
            Layout.fillWidth: true
            iconName: "org.choutes.settings-update-history"
            iconFallback: "edit-undo"
            title: modelData.title
            description: modelData.when
            Row {
                spacing: Theme.s2
                Button {
                    text: i18nc("@action:button", "Go back")
                    enabled: !recovery.busy
                    onClicked: {
                        confirm.number = modelData.number
                        confirm.pointTitle = modelData.title
                        confirm.open()
                    }
                }
                Button {
                    text: i18nc("@action:button", "Delete")
                    enabled: !recovery.busy
                    onClicked: {
                        page.deleting = modelData.number
                        page.deletingTitle = modelData.title
                        deleteDialog.open()
                    }
                }
            }
        }
    }

    ContentDialog {
        id: naming
        title: i18nc("@title:window", "Create a restore point")
        primaryText: i18nc("@action:button", "Create")
        primaryEnabled: pointName.text.trim().length > 0
        onAccepted: recovery.createRestorePoint(pointName.text)
        TextField {
            id: pointName
            Layout.fillWidth: true
            Layout.preferredWidth: 380
            placeholderText: i18nc("@info:placeholder", "A name, like \"Before new drivers\"")
            maximumLength: 60
        }
    }
    ContentDialog {
        id: confirm
        property int number: -1
        property string pointTitle: ""
        title: i18nc("@title:window", "Go back to this moment?")
        text: i18nc("@info %1 is a restore point", "Apps and system settings go back to \"%1\". Your files in your home folder stay. The computer restarts, so save your work first.", pointTitle)
        primaryText: i18nc("@action:button", "Go back and restart")
        onAccepted: recovery.goBack(number)
    }
    ContentDialog {
        id: deleteDialog
        title: i18nc("@title:window", "Delete this restore point?")
        text: i18nc("@info %1 is a restore point", "\"%1\" is deleted for good.", page.deletingTitle)
        primaryText: i18nc("@action:button", "Delete")
        onAccepted: recovery.deleteRestorePoint(page.deleting)
    }
}
