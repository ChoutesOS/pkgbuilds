/*
    Reset System: puts the computer back to a fresh ChoutesOS with the latest updates.
    Everything is erased: the accounts, every file of /home, the installed apps, and the
    settings. Three warnings, no typing: a tick ("I understand"), then two questions. While it
    prepares, the whole window waits with the stick figure. Then the updates are downloaded (the
    internet is needed only when there are new ones), the computer restarts, and the boot
    screen shows the reset. When the reset fails, nothing is changed.
    The work is done by /usr/lib/choutes/system-reset. Follows the light or dark colours.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 860
    height: 700
    minimumWidth: 740
    minimumHeight: 600
    visible: true
    color: theme.c.sidebar    // Raye Linux (Fluent): a darker window, lighter cards
    title: qsTr("Reset System")

    ChoutesBackdrop { }

    readonly property var info: JSON.parse(backend.resetInfo)
    readonly property bool possible: info.possible === true
    readonly property bool busy: backend.task === "reset"
    property bool understood: false
    property bool confirming: false
    // The last two of the three warnings (the first is "I understand"): 1, then 2.
    property int confirmStep: 1

    Flickable {
        id: flick
        objectName: "page"    // found by the package check
        anchors.fill: parent
        anchors.bottomMargin: bottom.height
        contentHeight: content.height + 56
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar { }

        Column {
            id: content
            x: 36
            y: 32
            width: flick.width - 72
            spacing: 18
            // rust-glass: the page comes into focus as it appears (opacity and a small spring of
            // size; reduced motion of Plasma turns the animations of Qt off by itself).
            transformOrigin: Item.Top
            ParallelAnimation {
                id: focusIn
                NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 250; easing.type: Easing.OutQuint }
                SpringAnimation { target: content; property: "scale"; from: 0.985; to: 1; spring: 4; damping: 0.45; epsilon: 0.0005 }
            }
            Component.onCompleted: focusIn.start()

            // Heading, with the stick figure at work.
            Row {
                spacing: 18
                ChoutesMascot {
                    scene: "repair"
                    size: 104
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Text {
                        text: qsTr("Reset System")
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.weight: Font.Bold
                    }
                    Text {
                        text: qsTr("Start over with a fresh ChoutesOS, as if it was just installed.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 14
                    }
                }
            }

            // The big warning.
            Rectangle {
                width: parent.width
                height: warnColumn.implicitHeight + 40
                radius: 18
                color: theme.c.dangerSoft
                border.width: 1
                border.color: theme.c.dangerBorder
                Row {
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 16
                    ChoutesIconTile {
                        size: 48
                        glyph: "alert"
                        tone: "danger"
                    }
                    Column {
                        id: warnColumn
                        width: parent.width - 64
                        spacing: 8
                        Text {
                            width: parent.width
                            text: qsTr("Everything on this computer will be erased")
                            color: theme.c.dangerText
                            font.family: "Inter"
                            font.pixelSize: 18
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: qsTr("Every account and all of its files: documents, pictures, music, videos, downloads, the desktop, and saved games. The apps you installed, your settings, saved Wi-Fi passwords, and browser data. None of it can be brought back afterwards.")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 13
                            lineHeight: 1.3
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: qsTr("Copy everything you want to keep to a USB drive or to the cloud first.")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // What happens.
            Text {
                text: qsTr("What happens")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            Repeater {
                model: [
                    { glyph: "download", title: qsTr("1. The newest updates are downloaded"),
                      text: qsTr("So the fresh system is up to date right away. The internet is only needed when there are updates that are not downloaded yet.") },
                    { glyph: "refresh", title: qsTr("2. The computer restarts and resets"),
                      text: qsTr("The start screen shows the progress. It can take from a few minutes to over an hour; keep the power on. If anything goes wrong, nothing is changed and your current system starts again.") },
                    { glyph: "sparkles", title: qsTr("3. ChoutesOS starts like new"),
                      text: qsTr("You set up an account again, just like the first time.") }
                ]
                delegate: Rectangle {
                    id: stepCard
                    required property var modelData
                    width: content.width
                    height: Math.max(76, stepText.implicitHeight + 32)
                    radius: 8
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    ChoutesIconTile {
                        x: 18
                        y: 16
                        size: 40
                        glyph: stepCard.modelData.glyph
                        tone: "accent"
                    }
                    Column {
                        id: stepText
                        x: 74
                        y: 16
                        width: parent.width - 92
                        spacing: 4
                        Text {
                            width: parent.width
                            text: stepCard.modelData.title
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: stepCard.modelData.text
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // When a reset is not possible here.
            Rectangle {
                width: parent.width
                visible: !root.possible && root.info.reason !== "checking"
                height: notPossible.implicitHeight + 32
                radius: 8
                color: theme.c.warningSoft
                border.width: 1
                border.color: theme.c.warningBorder
                Text {
                    id: notPossible
                    x: 18
                    y: 16
                    width: parent.width - 36
                    text: root.info.reason === "factory"
                          ? qsTr("This computer was installed before Reset System existed, so it has no factory copy to reset to. To start fresh, install ChoutesOS again from the installation medium.")
                          : qsTr("Reset System needs the disk layout that the ChoutesOS installer makes (btrfs). To start fresh on this computer, install ChoutesOS again from the installation medium.")
                    color: theme.c.warningText
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
            }
            Rectangle {
                width: parent.width
                visible: root.possible && root.info.battery === true
                height: batteryText.implicitHeight + 32
                radius: 8
                color: theme.c.warningSoft
                border.width: 1
                border.color: theme.c.warningBorder
                Text {
                    id: batteryText
                    x: 18
                    y: 16
                    width: parent.width - 36
                    text: qsTr("Plug in the charger first: a reset can take a long time, and it must not stop halfway.")
                    color: theme.c.warningText
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
            }

            // The first confirmation.
            Item {
                width: parent.width
                height: understandText.implicitHeight + 8
                visible: root.possible
                ChoutesCheck {
                    id: understandCheck
                    y: 2
                    checked: root.understood
                    active: !root.busy
                    onToggled: (value) => root.understood = value
                }
                Text {
                    id: understandText
                    x: 32
                    width: parent.width - 32
                    text: qsTr("I have copied everything I want to keep. I understand that every account, file, app, and setting on this computer will be erased.")
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        enabled: !root.busy
                        onClicked: root.understood = !root.understood
                    }
                }
            }
        }
    }

    // Bottom: the state of the work and the buttons.
    Rectangle {
        id: bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 76
        color: theme.c.sidebar
        Rectangle { width: parent.width; height: 1; color: theme.c.divider }
        Text {
            x: 36
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - buttons.width - 96
            text: backend.resetArmed ? qsTr("Restarting to reset…")
                  : root.busy ? backend.taskStatus
                  : backend.taskResult.indexOf("error: ") === 0 ? backend.taskResult.replace(/^error: /, "")
                  : qsTr("Nothing is erased until you confirm twice.")
            color: backend.taskResult.indexOf("error: ") === 0 && !root.busy ? theme.c.dangerText : theme.c.textMuted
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
                visible: root.busy && backend.canCancel
                label: qsTr("Cancel")
                glyph: "close"
                onActivated: backend.cancelTask()
            }
            ChoutesButton {
                visible: !root.busy
                label: qsTr("Close")
                onActivated: root.close()
            }
            ChoutesButton {
                primary: true
                glyph: "refresh"
                label: qsTr("Reset This Computer")
                active: root.possible && root.understood && !root.busy && !backend.resetArmed
                        && root.info.battery !== true && backend.task === ""
                onActivated: {
                    root.confirmStep = 1;
                    root.confirming = true;
                }
            }
        }
    }

    // The last two questions (no typing).
    Rectangle {
        anchors.fill: parent
        visible: root.confirming
        color: Qt.rgba(0, 0, 0, 0.55)
        MouseArea {
            anchors.fill: parent
            onClicked: root.confirming = false
            onWheel: (wheel) => wheel.accepted = true
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 480)
            height: dialogColumn.implicitHeight + 48
            radius: 20
            color: theme.c.surface
            border.width: 1
            border.color: theme.c.dangerBorder
            MouseArea { anchors.fill: parent }
            Column {
                id: dialogColumn
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 14
                Text {
                    width: parent.width
                    text: root.confirmStep === 1 ? qsTr("Erase everything and reset?") : qsTr("Last check: are you sure?")
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 19
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    text: root.confirmStep === 1
                          ? qsTr("Every account, file, application, and setting on this computer is erased. Copy what you want to keep to a USB drive or the cloud first.")
                          : qsTr("This cannot be undone. ChoutesOS downloads the newest updates, then restarts by itself and sets up a fresh system.")
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    ChoutesButton {
                        label: qsTr("Keep Everything")
                        onActivated: root.confirming = false
                    }
                    ChoutesButton {
                        primary: true
                        glyph: root.confirmStep === 1 ? "" : "trash"
                        label: root.confirmStep === 1 ? qsTr("Continue") : qsTr("Erase and Reset")
                        onActivated: {
                            if (root.confirmStep === 1) {
                                root.confirmStep = 2;
                                return;
                            }
                            root.confirming = false;
                            root.understood = false;
                            backend.startReset();
                        }
                    }
                }
            }
        }
    }

    // While the reset prepares: the whole window says so, with the ChoutesOS stick figure.
    Rectangle {
        anchors.fill: parent
        visible: root.busy || backend.resetArmed
        color: theme.c.bg
        MouseArea {
            anchors.fill: parent
            onWheel: (wheel) => wheel.accepted = true
        }
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 560)
            spacing: 16
            // The stick figure at work (a still picture).
            ChoutesMascot {
                anchors.horizontalCenter: parent.horizontalCenter
                scene: "repair"
                size: 180
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: backend.resetArmed ? qsTr("Restarting to reset…") : qsTr("Please wait, please take a moment")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 26
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: backend.resetArmed ? qsTr("The computer restarts by itself and sets up a fresh ChoutesOS.")
                      : (backend.taskStatus || qsTr("Getting the newest ChoutesOS ready…"))
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 14
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            ChoutesProgress {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 360
                value: -1
            }
            ChoutesButton {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.busy && backend.canCancel
                label: qsTr("Cancel")
                glyph: "close"
                onActivated: backend.cancelTask()
            }
        }
    }
}
