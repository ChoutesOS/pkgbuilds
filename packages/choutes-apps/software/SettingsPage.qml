// SPDX-License-Identifier: GPL-3.0-or-later
// The settings of Software: app updates, where apps come from, repairing
// the installed apps, what search shows, and which version this is.
import QtQuick
import QtQuick.Layouts
import org.choutes.software

PageScroll {
    id: page
    maxWidth: 820
    spacing: Theme.s7

    Text {
        Layout.fillWidth: true
        text: i18nc("@title the settings page of Software", "Settings")
        font: Theme.title
        color: Theme.text
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.s4
        SectionHeader { Layout.fillWidth: true; title: i18nc("@title", "App updates") }
        Choice {
            title: i18n("Check for app updates automatically")
            description: storeSettings.lastRun.length ? i18n("Software looks every %1 hours and tells you when app updates are ready. Settings > Updates looks after the system. Last check: %2", storeSettings.checkHours, storeSettings.lastRun) : i18n("Software looks every %1 hours and tells you when app updates are ready. Settings > Updates looks after the system.", storeSettings.checkHours)
            checked: storeSettings.autoUpdate
            onToggled: on => storeSettings.autoUpdate = on
        }
        Action {
            title: i18n("Updates for ChoutesOS")
            description: i18n("Settings > Updates installs them at restart, with the security fixes and the drivers.")
            buttonText: i18nc("@action:button", "Open Settings > Updates")
            onClicked: storeSettings.openSystemUpdates()
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.s4
        SectionHeader { Layout.fillWidth: true; title: i18nc("@title where apps are downloaded from", "Where apps come from") }
        Repeater {
            model: storeSettings.sources
            delegate: SourceRow {
                required property var modelData
                name: modelData.name
                detail: modelData.kind === "system"
                        ? modelData.components.join(", ")
                        : modelData.address
                on: modelData.enabled
            }
        }
        Component.onCompleted: storeSettings.readSources()
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.s4
        SectionHeader { Layout.fillWidth: true; title: i18nc("@title", "Repair") }
        Action {
            objectName: "repairPackages"
            title: i18n("Repair apps")
            description: storeSettings.maintenance === "repaired" ? i18n("Done. The installed apps are in order.")
                       : storeSettings.maintenance === "repairFailed" ? i18n("Some apps could not be repaired. Try again after a restart.")
                       : i18n("Checks the installed Flatpak apps, and fetches again what is missing or broken.")
            buttonText: storeSettings.maintenance === "repairing" ? i18nc("@info:status", "Repairing…") : i18nc("@action:button", "Repair")
            busy: storeSettings.maintenance === "repairing" || storeSettings.maintenance === "cleaning"
            onClicked: storeSettings.repair()
        }
        Action {
            objectName: "cleanDownloads"
            title: i18n("Remove unused runtimes")
            description: storeSettings.maintenance === "cleaned" ? i18n("Done. Installed apps are not touched.")
                       : storeSettings.maintenance === "cleanFailed" ? i18n("They could not be removed. Try again in a moment.")
                       : i18n("Frees the space of Flatpak runtimes that no app uses any more, with their data.")
            buttonText: storeSettings.maintenance === "cleaning" ? i18nc("@info:status", "Removing…") : i18nc("@action:button", "Remove")
            busy: storeSettings.maintenance === "repairing" || storeSettings.maintenance === "cleaning"
            onClicked: storeSettings.cleanDownloads()
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.s4
        SectionHeader { Layout.fillWidth: true; title: i18nc("@title", "Search") }
        Choice {
            title: i18n("Show system packages")
            description: i18n("Also list tools and other parts of the system when you search.")
            checked: storeSettings.showSystemPackages
            onToggled: on => storeSettings.showSystemPackages = on
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.s4
        SectionHeader { Layout.fillWidth: true; title: i18nc("@title", "About this app") }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: about.implicitHeight + 2 * Theme.s5
            radius: Theme.radiusControl
            color: Theme.cardSolid
            border.width: 1
            border.color: Theme.strokeSurface
            ColumnLayout {
                id: about
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Theme.s5
                spacing: Theme.s1
                Text {
                    text: i18n("Software")
                    font: Theme.bodyStrong
                    color: Theme.text
                }
                Text {
                    text: Qt.application.version !== "" ? i18nc("@info %1 is a version number", "Version %1", Qt.application.version)
                                                        : i18nc("@info", "Version unknown")
                    font: Theme.caption
                    color: Theme.textSecondary
                }
                Text {
                    text: i18nc("@info", "Part of ChoutesOS. Free and open source (GPL-3.0-or-later), no telemetry.")
                    font: Theme.caption
                    color: Theme.textTertiary
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }
        }
    }

    // a place apps come from, as it is: nothing to change here
    component SourceRow: Rectangle {
        id: source
        property string name
        property string detail
        property bool on: true
        Layout.fillWidth: true
        implicitHeight: Math.max(56, sourceWords.implicitHeight + 2 * Theme.s4)
        radius: Theme.radiusControl
        color: Theme.cardSolid
        border.width: 1
        border.color: Theme.strokeSurface
        Accessible.role: Accessible.StaticText
        Accessible.name: name + ", " + (on ? i18nc("@info a source is used", "In use") : i18nc("@info a source is not used", "Not in use"))
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.s5
            anchors.rightMargin: Theme.s5
            spacing: Theme.s5
            ColumnLayout {
                id: sourceWords
                Layout.fillWidth: true
                spacing: Theme.s1
                Text {
                    Layout.fillWidth: true
                    text: source.name
                    font: Theme.body
                    color: Theme.text
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: source.detail
                    font: Theme.caption
                    color: Theme.textSecondary
                    elide: Text.ElideMiddle
                }
            }
            Text {
                text: source.on ? i18nc("@info a source is used", "In use") : i18nc("@info a source is not used", "Not in use")
                font: Theme.body
                color: Theme.textSecondary
            }
        }
    }

    // one line of a section: what it does and a button
    component Action: Rectangle {
        id: action
        property string title
        property string description
        property string buttonText
        property bool busy: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: Math.max(64, actionWords.implicitHeight + 2 * Theme.s4)
        radius: Theme.radiusControl
        color: Theme.cardSolid
        border.width: 1
        border.color: Theme.strokeSurface
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.s5
            anchors.rightMargin: Theme.s5
            spacing: Theme.s5
            ColumnLayout {
                id: actionWords
                Layout.fillWidth: true
                spacing: Theme.s1
                Text {
                    Layout.fillWidth: true
                    text: action.title
                    font: Theme.body
                    color: Theme.text
                    wrapMode: Text.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    text: action.description
                    font: Theme.caption
                    color: Theme.textSecondary
                    wrapMode: Text.Wrap
                }
            }
            Button {
                text: action.buttonText
                enabled: !action.busy
                Accessible.description: action.title
                onClicked: action.clicked()
            }
        }
    }

    // one line of a section: what it does and a switch
    component Choice: Rectangle {
        id: choice
        property string title
        property string description
        property bool checked: false
        signal toggled(bool on)

        Layout.fillWidth: true
        implicitHeight: Math.max(64, words.implicitHeight + 2 * Theme.s4)
        radius: Theme.radiusControl
        color: choiceHover.hovered ? Theme.cardSolidHover : Theme.cardSolid
        border.width: 1
        border.color: Theme.strokeSurface
        activeFocusOnTab: true
        Accessible.role: Accessible.CheckBox
        Accessible.name: title
        Accessible.description: description
        Accessible.checked: checked
        Keys.onSpacePressed: choice.toggled(!choice.checked)
        HoverHandler { id: choiceHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: choice.toggled(!choice.checked) }
        FocusRing { shown: choice.activeFocus }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.s5
            anchors.rightMargin: Theme.s5
            spacing: Theme.s5
            ColumnLayout {
                id: words
                Layout.fillWidth: true
                spacing: Theme.s1
                Text {
                    Layout.fillWidth: true
                    text: choice.title
                    font: Theme.body
                    color: Theme.text
                    wrapMode: Text.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    text: choice.description
                    font: Theme.caption
                    color: Theme.textSecondary
                    wrapMode: Text.Wrap
                }
            }
            Text {
                text: choice.checked ? i18nc("@info a switch is on", "On") : i18nc("@info a switch is off", "Off")
                font: Theme.body
                color: Theme.textSecondary
            }
            Rectangle {
                implicitWidth: 40
                implicitHeight: 20
                radius: 10
                color: choice.checked ? Theme.accent : "transparent"
                border.width: choice.checked ? 0 : 1
                border.color: Theme.textSecondary
                Rectangle {
                    width: choice.checked ? 12 : 10
                    height: width
                    radius: width / 2
                    x: choice.checked ? parent.width - width - 4 : 5
                    anchors.verticalCenter: parent.verticalCenter
                    color: choice.checked ? Theme.textOnAccent : Theme.textSecondary
                    Behavior on x { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingEnter } }
                }
            }
        }
    }
}
