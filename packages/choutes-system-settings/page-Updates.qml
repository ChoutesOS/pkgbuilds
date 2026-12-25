/*
    Updates: the system updates of ChoutesOS (the ChoutesOS packages, the kernel, the system
    packages). They are downloaded now and installed while the computer starts again, with the
    progress on the screen: Restart Now when the update is ready, or a shutdown and a new start.
    Software updates the applications.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("Updates")

    property var u: JSON.parse(backend.updates)
    property bool showAll: false
    property bool copied: false
    Connections {
        target: backend
        function onUpdatesChanged() { page.u = JSON.parse(backend.updates) }
    }
    readonly property bool busy: u.task !== ""
    readonly property bool done: u.result.indexOf("ok: ") === 0
    readonly property bool failed: u.result.indexOf("error: ") === 0

    // A new version of ChoutesOS.
    Rectangle {
        width: parent.width
        visible: page.u.release !== "" && !page.u.waiting
        height: releaseCol.implicitHeight + 32
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: theme.c.accent
        SettingsTile { id: releaseTile; glyph: "sparkles"; size: 40; x: 18; anchors.verticalCenter: parent.verticalCenter }
        Column {
            id: releaseCol
            x: 74; width: parent.width - 92
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text { text: qsTr("ChoutesOS %1 is available").arg(page.u.release); color: theme.c.text; font.pixelSize: 16; font.weight: Font.DemiBold }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: (page.u.current !== "" ? qsTr("This computer runs ChoutesOS %1. ").arg(page.u.current) : "")
                      + qsTr("The new version comes with the update below.")
                color: theme.c.textMuted; font.pixelSize: 13
            }
        }
    }

    // The state: checking, a problem, up to date, or the updates that wait.
    Rectangle {
        width: parent.width
        height: 96
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        SettingsTile {
            x: 20; anchors.verticalCenter: parent.verticalCenter
            size: 48
            glyph: page.u.checking ? "refresh" : page.u.error !== "" ? "alert" : page.u.list.length === 0 ? "check" : "download"
            spinning: page.u.checking
        }
        Column {
            x: 84
            width: parent.width - 84 - checkButton.width - 40
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                width: parent.width; elide: Text.ElideRight
                text: page.u.checking ? qsTr("Checking for updates…")
                    : page.u.error !== "" ? qsTr("Could not check for updates")
                    : page.u.waiting ? qsTr("An update is ready to install")
                    : page.u.list.length === 0 ? qsTr("ChoutesOS is up to date")
                    : qsTr("%n update(s) available", "", page.u.list.length)
                color: theme.c.text; font.pixelSize: 18; font.weight: Font.DemiBold
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: page.u.error !== "" ? page.u.error
                    : (page.u.checkedAt !== "" ? qsTr("Checked %1").arg(page.u.checkedAt) : "")
                      + (page.u.bytes > 0 && !page.u.waiting ? "  \u00b7  " + qsTr("%1 to download").arg(backend.sizeText(page.u.bytes)) : "")
                color: theme.c.textMuted; font.pixelSize: 13
            }
        }
        SettingsButton {
            id: checkButton
            anchors.right: parent.right; anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            glyph: "refresh"
            text: page.u.checking ? qsTr("Checking…") : qsTr("Check now")
            enabled: !page.u.checking && !page.busy && page.u.paused === ""
            onClicked: backend.checkUpdates()
        }
    }

    // Ready: installed at the next start. Restart Now, or later (a shutdown works too).
    Rectangle {
        width: parent.width
        visible: page.u.waiting && !page.busy
        height: readyCol.implicitHeight + 36
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: theme.c.accent
        SettingsTile { glyph: "power"; size: 40; x: 18; y: 18 }
        Column {
            id: readyCol
            x: 74; y: 18; width: parent.width - 92
            spacing: 10
            Text { text: qsTr("Restart to finish the update"); color: theme.c.text; font.pixelSize: 16; font.weight: Font.DemiBold }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("The update is downloaded. It is installed while the computer starts again, with the progress on the screen. Save your work, then restart now. If you shut the computer down instead, the update is installed the next time it starts.")
                color: theme.c.textMuted; font.pixelSize: 13
            }
            Row {
                spacing: 8
                SettingsButton { primary: true; glyph: "power"; text: qsTr("Restart now"); onClicked: backend.restartNow() }
                SettingsButton { text: qsTr("Cancel the update"); onClicked: backend.cancelUpdate() }
            }
        }
    }

    // Working: what the update does now.
    Rectangle {
        width: parent.width
        visible: page.busy
        height: workCol.implicitHeight + 36
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        Column {
            id: workCol
            x: 20; y: 18; width: parent.width - 40
            spacing: 10
            Text { text: qsTr("Downloading the update…"); color: theme.c.text; font.pixelSize: 15; font.weight: Font.DemiBold }
            Rectangle {
                width: parent.width; height: 6; radius: 3
                color: theme.c.surfaceAlt
                clip: true
                Rectangle {
                    id: bar
                    height: parent.height; radius: 3
                    color: theme.c.accent
                    width: page.u.progress >= 0 ? parent.width * page.u.progress : parent.width * 0.3
                    x: page.u.progress >= 0 ? 0 : sweep.value
                    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }
                }
                NumberAnimation {
                    id: sweep
                    property real value: 0
                    target: sweep; property: "value"
                    from: -bar.width; to: workCol.width
                    duration: 1400; loops: Animation.Infinite
                    running: page.busy && page.u.progress < 0
                }
            }
            Text { width: parent.width; elide: Text.ElideRight; text: page.u.status; color: theme.c.textMuted; font.pixelSize: 12 }
        }
    }

    // The result of the last run.
    Rectangle {
        width: parent.width
        visible: page.u.result !== "" && !page.busy && !(page.done && page.u.waiting)
        height: resultCol.implicitHeight + 32
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: page.failed ? theme.c.warningText : theme.c.border
        SettingsTile { glyph: page.failed ? "alert" : "check"; size: 32; x: 18; y: 16 }
        Column {
            id: resultCol
            x: 64; y: 16; width: parent.width - 82
            spacing: 8
            Text { width: parent.width; wrapMode: Text.WordWrap; text: page.u.result.replace(/^(ok|error): /, ""); color: theme.c.text; font.pixelSize: 13 }
            Row {
                visible: page.failed && page.u.log !== ""
                spacing: 8
                SettingsButton {
                    glyph: page.copied ? "check" : "code"
                    text: page.copied ? qsTr("Copied") : qsTr("Copy the log")
                    onClicked: { backend.copyUpdateLog(); page.copied = true; copiedTimer.restart(); }
                }
                Text { text: qsTr("Send it on the ChoutesOS Discord server, and we will help."); color: theme.c.textMuted; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        Timer { id: copiedTimer; interval: 2000; onTriggered: page.copied = false }
    }

    // Paused.
    SettingsRow {
        visible: page.u.paused !== ""
        glyph: "clock"
        title: qsTr("Updates are paused until %1").arg(page.u.paused)
        subtitle: qsTr("No checks and no notifications until then")
        SettingsButton { text: qsTr("Resume"); anchors.verticalCenter: parent.verticalCenter; onClicked: backend.resumeUpdates() }
    }

    // The updates.
    SettingsSection { visible: page.u.list.length > 0 && !page.u.waiting; text: qsTr("What is updated") }
    Repeater {
        model: page.u.waiting ? [] : page.showAll ? page.u.list : page.u.list.slice(0, 8)
        delegate: SettingsRow {
            required property var modelData
            glyph: modelData.repo === "choutes" ? (modelData.name.indexOf("linux-choutes") === 0 ? "kernel" : "sparkles") : "package"
            title: modelData.name
            subtitle: (modelData.description || "") + (modelData.description ? "  \u00b7  " : "") + (modelData.old ? modelData.old + "  \u2192  " + modelData.new
                                        : (modelData.replaces ? "Replaces " + modelData.replaces + "  \u00b7  " : "New  \u00b7  ") + modelData.new)
            Text {
                visible: (modelData.bytes || 0) > 0
                text: backend.sizeText(modelData.bytes || 0)
                color: theme.c.textMuted; font.pixelSize: 12
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    SettingsButton {
        visible: !page.u.waiting && page.u.list.length > 8
        text: page.showAll ? qsTr("Show fewer") : qsTr("Show all %1").arg(page.u.list.length)
        onClicked: page.showAll = !page.showAll
    }
    Item { width: 1; height: 8 }
    Row {
        visible: page.u.list.length > 0 && !page.u.waiting && page.u.paused === ""
        spacing: 12
        SettingsButton {
            primary: true
            glyph: "download"
            text: qsTr("Download and install (%1)").arg(page.u.list.length)
            enabled: !page.busy && !page.u.checking
            onClicked: backend.installUpdates()
        }
    }
    Text {
        visible: page.u.list.length > 0 && !page.u.waiting
        width: parent.width
        topPadding: 6
        wrapMode: Text.WordWrap
        text: qsTr("ChoutesOS and its system packages are always updated together, the safe way. A restore point is saved first. The update is downloaded now and installed while the computer starts again; you choose when to restart. Your applications are updated in Software.")
        color: theme.c.textMuted; font.pixelSize: 12
    }

    SettingsSection { text: qsTr("Options") }
    SettingsRow {
        glyph: "clock"
        title: qsTr("Pause updates")
        subtitle: qsTr("No checks and no notifications for a while")
        dim: page.u.paused !== ""
        SettingsDropdown {
            implicitWidth: 180
            anchors.verticalCenter: parent.verticalCenter
            model: backend.pauseChoices.map(d => d === 30 ? qsTr("1 month") : qsTr("%n week(s)", "", d / 7))
            currentIndex: -1
            emptyText: qsTr("Choose")
            enabled: page.u.paused === "" && !page.busy && !page.u.waiting
            onActivated: (i) => backend.pauseUpdates(backend.pauseChoices[i])
        }
    }
}
