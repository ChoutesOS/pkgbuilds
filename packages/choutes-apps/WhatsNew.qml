/*
    What's New: shown once, after the login that follows an update installed at a restart
    (/usr/lib/choutes/update-result starts it with --app whatsnew --once). It is not in the
    application menu and cannot be opened by hand. It tells what changed: the new ChoutesOS
    version, the notes of the ChoutesOS apps and the desktop, a new kernel and
    whether it is running, and every other package, with the old and the new version. When the
    update failed, it says so, with the reason and where the log is.
    The data comes from backend.whatsNew (JSON, see whats_new() in choutes-apps).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 780
    height: 680
    minimumWidth: 640
    minimumHeight: 520
    visible: true
    color: theme.c.sidebar
    title: ok ? qsTr("What's New") : qsTr("Update did not finish")

    ChoutesBackdrop { }

    readonly property var info: JSON.parse(backend.whatsNew)
    readonly property bool ok: info.state !== "failed"
    readonly property var highlights: info.highlights || []
    readonly property var changes: info.changes || []
    property bool showAll: false

    ChoutesFrame {
        id: frame
        appName: qsTr("What's New")
        appIcon: "file://" + backend.dataDir + "/choutes-whats-new.svg"
        appGlyph: "sparkles"
        footerHeight: bottom.height
        settings: false
        sections: [
            { label: qsTr("Overview"), glyph: "sparkles", target: headCard },
            { label: qsTr("Kernel"), glyph: "kernel", target: kernelCard },
            { label: qsTr("Report a problem"), glyph: "help", target: reportCard },
            { label: qsTr("New in ChoutesOS"), glyph: "package", target: notesHeader },
            { label: qsTr("Everything updated"), glyph: "layers", target: othersCard }
        ]

        Column {
            id: content
            width: parent.width
            spacing: 18

            // The heading, on a calm card (an error card when the update did not finish).
            Rectangle {
                id: headCard
                width: parent.width
                height: heroRow.implicitHeight + 48
                radius: theme.windows10 ? 0 : 16
                color: root.ok ? theme.c.surface : theme.c.dangerSoft
                border.width: 1
                border.color: root.ok ? theme.c.border : theme.c.dangerBorder
                Row {
                    id: heroRow
                    x: 24
                    y: 24
                    width: parent.width - 48
                    spacing: 20
                    Image {
                        width: 84
                        height: 84
                        anchors.verticalCenter: parent.verticalCenter
                        source: "file:///usr/share/choutes/logo/choutes-icon-512.png"
                        sourceSize.width: 168
                        sourceSize.height: 168
                        smooth: true
                        visible: status === Image.Ready
                    }
                    Column {
                        width: parent.width - 104
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Text {
                            width: parent.width
                            text: root.ok ? qsTr("What's new in ChoutesOS") : qsTr("The update did not finish")
                            color: root.ok ? theme.c.text : theme.c.dangerText
                            font.family: "Inter"
                            font.pixelSize: 26
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: root.ok
                                  ? (root.info.release ? qsTr("Your computer now runs ChoutesOS %1. Your files and settings are as they were.").arg(root.info.release.new)
                                                       : qsTr("The update was installed at the restart. Your files and settings are as they were."))
                                  : qsTr("Your files and settings are as they were. Software can start the update again.")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 14
                            lineHeight: 1.3
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            text: root.info.date || ""
                            visible: text !== ""
                            color: theme.c.textFaint
                            font.family: "Inter"
                            font.pixelSize: 12
                        }
                    }
                }
            }

            // A failed update: the reason and the log.
            Rectangle {
                visible: !root.ok
                width: parent.width
                height: visible ? failColumn.implicitHeight + 40 : 0
                radius: theme.windows10 ? 0 : 16
                color: theme.c.dangerSoft
                border.width: 1
                border.color: theme.c.dangerBorder
                Row {
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 16
                    ChoutesIconTile { size: 44; glyph: "alert"; tone: "danger" }
                    Column {
                        id: failColumn
                        width: parent.width - 60
                        spacing: 8
                        Text {
                            width: parent.width
                            text: root.info.text || qsTr("The update could not be installed.")
                            color: theme.c.dangerText
                            font.family: "Inter"
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            visible: (root.info.detail || "") !== ""
                            text: qsTr("Reason: %1").arg(root.info.detail || "")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: qsTr("Open Software to try again. The details are in %1.").arg(root.info.log || "/var/log/choutes-offline-update.log")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // The kernel: new version, and whether it runs already.
            Rectangle {
                id: kernelCard
                visible: root.ok && !!root.info.kernel
                width: parent.width
                height: visible ? kernelColumn.implicitHeight + 36 : 0
                radius: theme.windows10 ? 0 : 16
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Row {
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 16
                    ChoutesIconTile { size: 44; glyph: "kernel"; tone: root.info.kernel && root.info.kernel.running ? "success" : "warning" }
                    Column {
                        id: kernelColumn
                        width: parent.width - 60
                        spacing: 4
                        Text {
                            width: parent.width
                            text: root.info.kernel ? qsTr("New kernel %1").arg(root.info.kernel.new) : ""
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: !root.info.kernel ? ""
                                  : root.info.kernel.running
                                    ? (root.info.kernel.old === "-"
                                       ? qsTr("Installed and running (%1).").arg(root.info.kernel.label)
                                       : qsTr("Installed and running (%1, before %2).").arg(root.info.kernel.label).arg(root.info.kernel.old))
                                    : qsTr("Installed. This computer started with %1: choose the new kernel in the boot menu, or restart once more.").arg(root.info.kernel.current)
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            lineHeight: 1.3
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // Always shown: how to report a problem.
            Rectangle {
                id: reportCard
                width: content.width
                height: reportRow.implicitHeight + 32
                radius: theme.windows10 ? 0 : 16
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Row {
                    id: reportRow
                    x: 16
                    y: 16
                    width: parent.width - 32
                    spacing: 14
                    Image {
                        id: discordIcon
                        width: 40
                        height: 40
                        anchors.verticalCenter: parent.verticalCenter
                        source: "file:///usr/share/icons/Choutes-purple/apps/scalable/discord.svg"
                        sourceSize.width: 80
                        sourceSize.height: 80
                        smooth: true
                        visible: status === Image.Ready
                    }
                    ChoutesIconTile {
                        visible: !discordIcon.visible
                        anchors.verticalCenter: parent.verticalCenter
                        size: 40
                        glyph: "help"
                        tone: "accent"
                    }
                    Column {
                        width: parent.width - 54 - reportButtons.width - 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Text {
                            width: parent.width
                            text: qsTr("Found a bug? We would love to hear about it.")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: qsTr("Every report helps us make ChoutesOS better. Please tell us on Discord or GitHub.")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            lineHeight: 1.3
                            wrapMode: Text.WordWrap
                        }
                    }
                    Row {
                        id: reportButtons
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        ChoutesButton {
                            compact: true
                            label: qsTr("Discord")
                            glyph: "users"
                            onActivated: backend.openUrl("https://discord.gg/nYdsKv7Fra")
                        }
                        ChoutesButton {
                            compact: true
                            label: qsTr("GitHub")
                            glyph: "code"
                            onActivated: backend.openUrl("https://github.com/ChoutesOS/ChoutesOS/issues")
                        }
                    }
                }
            }

            // The notes of the ChoutesOS packages.
            Text {
                id: notesHeader
                visible: root.ok && root.highlights.length > 0
                text: qsTr("New in ChoutesOS")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
            Repeater {
                model: root.ok ? root.highlights : []
                delegate: Rectangle {
                    required property var modelData
                    width: content.width
                    height: noteColumn.implicitHeight + 32
                    radius: theme.windows10 ? 0 : 16
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    Row {
                        x: 16
                        y: 16
                        width: parent.width - 32
                        spacing: 14
                        ChoutesIconTile { size: 40; glyph: modelData.glyph || "sparkles"; tone: "accent" }
                        Column {
                            id: noteColumn
                            width: parent.width - 54
                            spacing: 4
                            Row {
                                spacing: 10
                                Text {
                                    text: modelData.title
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }
                                ChoutesBadge { text: modelData.version; tone: "neutral"; anchors.verticalCenter: parent.verticalCenter }
                            }
                            Text {
                                width: parent.width
                                text: modelData.text
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 13
                                lineHeight: 1.3
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }

            // Everything else that was updated.
            Rectangle {
                id: othersCard
                visible: root.ok && root.changes.length > 0
                width: parent.width
                height: visible ? allColumn.implicitHeight + 36 : 0
                radius: theme.windows10 ? 0 : 16
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: allColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 12
                    Row {
                        width: parent.width
                        spacing: 14
                        ChoutesIconTile { size: 40; glyph: "package"; tone: "neutral" }
                        Column {
                            width: parent.width - 54 - showButton.width - 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text {
                                width: parent.width
                                text: qsTr("%n package(s) updated", "", root.info.updated || 0)
                                      + ((root.info.added || 0) > 0 ? " · " + qsTr("%n new", "", root.info.added) : "")
                                      + ((root.info.removed || 0) > 0 ? " · " + qsTr("%n removed", "", root.info.removed) : "")
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                wrapMode: Text.WordWrap
                            }
                            Text {
                                width: parent.width
                                text: (root.info.groups || []).join(" · ")
                                visible: text !== ""
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                        }
                        ChoutesButton {
                            id: showButton
                            compact: true
                            anchors.verticalCenter: parent.verticalCenter
                            label: root.showAll ? qsTr("Hide") : qsTr("Show all")
                            glyph: "layers"
                            onActivated: root.showAll = !root.showAll
                        }
                    }
                    Column {
                        visible: root.showAll
                        width: parent.width
                        spacing: 0
                        Repeater {
                            model: root.showAll ? root.changes : []
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: allColumn.width
                                height: 30
                                color: index % 2 ? "transparent" : theme.c.surfaceAlt
                                radius: theme.windows10 ? 0 : 10
                                Text {
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width * 0.45
                                    text: modelData.name
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width * 0.5
                                    horizontalAlignment: Text.AlignRight
                                    text: modelData.old === "" ? qsTr("new: %1").arg(modelData.new)
                                          : modelData.new === "" ? qsTr("removed (%1)").arg(modelData.old)
                                          : modelData.old + "  →  " + modelData.new
                                    color: theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    elide: Text.ElideLeft
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: bottom
        anchors.left: parent.left
        anchors.leftMargin: frame.paneWidth
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        height: 76
        color: theme.c.bar
        radius: theme.windows10 ? 0 : 22
        border.width: 1
        border.color: theme.c.border
        Text {
            x: 36
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - buttons.width - 96
            text: qsTr("This window is shown once after an update.")
            color: theme.c.textMuted
            font.family: "Inter"
            font.pixelSize: 13
            elide: Text.ElideRight
        }
        Row {
            id: buttons
            anchors.right: parent.right
            anchors.rightMargin: 36
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            ChoutesButton {
                label: qsTr("Open Software")
                glyph: "store"
                onActivated: { backend.whatsNewOpenSoftware(); Qt.quit() }
            }
            ChoutesButton {
                label: root.ok ? qsTr("Done") : qsTr("Close")
                glyph: "check"
                primary: true
                onActivated: Qt.quit()
            }
        }
    }
}
