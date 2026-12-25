// SPDX-License-Identifier: GPL-3.0-or-later
// ChoutesOS Update › Optional updates: the drivers ChoutesOS's Drivers finds
// for the devices of this PC, with the one it recommends and the one in use.
// A driver goes in or out at the next restart, on the boot screen.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings page", "ChoutesOS Update"), target: "update" },
             { text: i18nc("@title settings page", "Optional updates") }]

    property string result: ""          // "installed", "removed", "failed"
    property string resultPackage: ""

    DriverUpdates {
        id: drivers
        onFinished: (pkg, removed, ok) => {
            page.resultPackage = pkg
            page.result = !ok ? "failed" : removed ? "removed" : "installed"
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s4
        text: i18nc("@info", "The drivers ChoutesOS installs keep your PC working. If a device has a specific problem, one of these may help.")
        font: Theme.body
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }

    InfoBar {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        open: page.result !== ""
        severity: page.result === "failed" ? "error" : "success"
        title: page.result === "failed" ? i18nc("@info", "That didn't work")
             : page.result === "removed" ? i18nc("@info %1 is a driver", "%1 is removed at the next restart", page.resultPackage)
             : i18nc("@info %1 is a driver", "%1 is installed at the next restart", page.resultPackage)
        message: page.result === "failed" ? i18nc("@info", "Check your internet connection and try again.")
                                          : i18nc("@info", "Restart your PC when you're ready. The boot screen shows the progress.")
        onClosed: page.result = ""
    }

    Expander {
        searchId: "driver-updates"
        expanded: true
        iconName: "org.choutes.settings-drivers"
        iconFallback: "preferences-system-hardware"
        title: i18nc("@title", "Driver updates")
        description: !drivers.supported ? i18nc("@info", "ChoutesOS can't look for drivers on this PC")
                   : drivers.checking && drivers.count === 0 ? i18nc("@info", "Looking for drivers…")
                   : drivers.count === 0 ? i18nc("@info", "No extra drivers for your devices")
                   : i18ncp("@info", "%1 driver for your devices", "%1 drivers for your devices", drivers.count)
        headerContent: Button {
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            visible: drivers.supported
            enabled: !drivers.checking && drivers.busyPackage === ""
            text: i18nc("@action:button", "Check again")
            onClicked: drivers.refresh()
        }

        Repeater {
            model: drivers
            delegate: ExpanderRow {
                id: row
                required property var model
                readonly property bool busy: drivers.busyPackage === model.package
                title: model.device
                description: {
                    const parts = [model.label]
                    if (model.recommended)
                        parts.push(i18nc("@info driver", "Recommended"))
                    if (busy)
                        parts.push(drivers.busyRemoving ? i18nc("@info", "Getting ready…") : i18nc("@info", "Downloading…"))
                    else if (model.state === "installed")
                        parts.push(i18nc("@info driver", "In use"))
                    else if (model.state === "builtin")
                        parts.push(i18nc("@info driver", "Built into ChoutesOS"))
                    return parts.join(" · ")
                }

                RowLayout {
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    spacing: Theme.s3
                    ProgressBar {
                        visible: row.busy
                        Layout.preferredWidth: 120
                        indeterminate: drivers.busyPercent <= 0
                        value: drivers.busyPercent / 100
                    }
                    Button {
                        visible: !row.busy && row.model.state === "installable"
                        accent: row.model.recommended
                        enabled: drivers.busyPackage === "" && !drivers.checking
                        text: i18nc("@action:button", "Install")
                        Accessible.description: row.model.label
                        onClicked: drivers.install(row.model.package)
                    }
                    Button {
                        visible: !row.busy && row.model.state === "installed" && !row.model.builtin
                        enabled: drivers.busyPackage === "" && !drivers.checking
                        text: i18nc("@action:button", "Remove")
                        Accessible.description: row.model.label
                        onClicked: {
                            removeDialog.packageName = row.model.label
                            removeDialog.choice = row.model.package
                            removeDialog.open()
                        }
                    }
                }
            }
        }
    }

    ContentDialog {
        id: removeDialog
        property string packageName
        property string choice
        title: i18nc("@title:window %1 is a driver", "Remove %1?", packageName)
        text: i18nc("@info", "At the next restart your device goes back to the driver built into ChoutesOS. You can install this one again from here.")
        primaryText: i18nc("@action:button", "Remove")
        onAccepted: drivers.remove(choice)
    }
}
