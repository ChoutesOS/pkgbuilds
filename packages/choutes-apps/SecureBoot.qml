/*
    Secure Boot: its own window since 5.5.18 (it was a card on the Updates page of Software, which
    is only for finding apps, AppImages and updates). In the frame of every ChoutesOS app
    (ChoutesFrame: the Raye Linux navigation pane with the rust-glass light): the Choutes Kernel
    card, the three steps, and the card that does the work (SecureBootCard.qml).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 1000
    height: 720
    minimumWidth: 780
    minimumHeight: 540
    visible: true
    // As in Raye Linux (Fluent): a darker window with lighter cards on it.
    color: theme.c.sidebar
    title: qsTr("Secure Boot")

    ChoutesBackdrop { }

    readonly property var sb: JSON.parse(backend.secureBootInfo || "{}")
    readonly property bool known: sb.uefi !== undefined
    readonly property bool working: backend.task === "secureboot"
    // 0: not set up, 1: set up (key waits), 2: key enrolled, 3: on
    readonly property int step: !known ? 0
        : (sb.secureboot === "on") ? 3
        : sb.key === "enrolled" && sb.prepared === "yes" ? 2
        : sb.prepared === "yes" ? 1 : 0

    ChoutesFrame {
        id: frame
        appName: qsTr("Secure Boot")
        appIcon: "file://" + backend.dataDir + "/choutes-secure-boot.svg"
        appGlyph: "shield"
        subtitle: qsTr("Some games and programs need Secure Boot. ChoutesOS signs its startup files with this computer's own key, so the computer starts with Secure Boot on.")
        sections: {
            var list = [];
            if (kernelCard.visible)
                list.push({ label: qsTr("Choutes Kernel"), glyph: "kernel", target: kernelCard });
            list.push({ label: qsTr("Setup"), glyph: "shield", target: steps.visible ? steps : card.visible ? card : note });
            return list;
        }

        Column {
            id: content
            width: parent.width
            spacing: 16

            // The Choutes Kernel: one kernel for every computer, with NVIDIA and Secure Boot support.
            // Shown until this computer runs it.
            Rectangle {
                id: kernelCard
                width: parent.width
                visible: !/-choutes$/.test(backend.runningKernel)
                height: kernelRow.implicitHeight + 36
                radius: 10
                color: theme.c.accentSoft
                border.width: 1
                border.color: theme.c.accentSoftBorder
                MouseArea { id: kernelArea; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                ChoutesSheen { radius: 8; hovered: kernelArea.containsMouse; pointerX: kernelArea.mouseX; pointerY: kernelArea.mouseY; rim: false }
                Row {
                    id: kernelRow
                    x: 22
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 44
                    spacing: 16
                    ChoutesIconTile {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 46
                        glyph: "kernel"
                        tone: "accent"
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 62
                        spacing: 4
                        Text {
                            width: parent.width
                            text: qsTr("The new Choutes Kernel supports NVIDIA and Secure Boot")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 17
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: qsTr("ChoutesOS now has one kernel for every computer, tuned for games and the desktop. It comes with NVIDIA drivers built for it, and it works with Secure Boot. The next system update moves this computer to it, then a restart starts it.")
                            color: theme.c.accentText
                            font.family: "Inter"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // The three steps; the one to do now is marked.
            Row {
                id: steps
                width: parent.width
                spacing: 12
                visible: card.visible && card.stage !== "own" && card.stage !== "blocked"
                Repeater {
                    model: [qsTr("Set up the key"), qsTr("Enroll it at the restart"), qsTr("Turn on in the firmware")]
                    delegate: Rectangle {
                        required property int index
                        required property string modelData
                        readonly property bool done: root.step > index
                        readonly property bool current: root.step === index
                        width: (steps.width - 24) / 3
                        height: 64
                        radius: 10
                        color: current ? theme.c.accentSoft : theme.c.surface
                        border.width: 1
                        border.color: current ? theme.c.accentSoftBorder : done ? theme.c.successBorder : theme.c.border
                        Row {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 28
                            spacing: 12
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 28
                                height: 28
                                radius: 14
                                color: done ? theme.c.success : current ? theme.c.accent : "transparent"
                                border.width: done || current ? 0 : 1
                                border.color: theme.c.border
                                Text {
                                    anchors.centerIn: parent
                                    text: done ? "✓" : (index + 1)
                                    color: done || current ? theme.c.onAccent : theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 40
                                text: modelData
                                color: current || done ? theme.c.text : theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 13
                                font.weight: current ? Font.DemiBold : Font.Normal
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }

            SecureBootCard {
                id: card
                width: parent.width
                busy: backend.task !== ""
            }

            // A computer that cannot use Secure Boot of ChoutesOS: say why, so the window is never empty.
            Rectangle {
                id: note
                width: parent.width
                visible: (root.known || root.sb.missing === "yes") && !card.visible
                height: visible ? noteText.implicitHeight + 36 : 0
                radius: 10
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Text {
                    id: noteText
                    x: 18
                    y: 18
                    width: parent.width - 36
                    wrapMode: Text.WordWrap
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 13
                    text: root.sb.missing === "yes"
                          ? qsTr("The Secure Boot tools are not installed yet. Install the latest updates, then open Secure Boot again.")
                          : qsTr("This computer starts in the old BIOS mode. Secure Boot needs UEFI, which is chosen in the firmware settings before ChoutesOS is installed.")
                }
            }

            // What is being done now, and how it ended.
            Rectangle {
                width: parent.width
                visible: root.working || (backend.taskResult !== "" && backend.task === "")
                height: visible ? taskCol.implicitHeight + 32 : 0
                radius: 10
                color: theme.c.surface
                border.width: 1
                border.color: backend.taskResult.indexOf("error") === 0 && !root.working ? theme.c.dangerBorder : theme.c.border
                Column {
                    id: taskCol
                    x: 18
                    y: 16
                    width: parent.width - 36
                    spacing: 10
                    Text {
                        width: parent.width
                        text: root.working ? backend.taskStatus : backend.taskResult.replace(/^(ok|error): /, "")
                        color: backend.taskResult.indexOf("error") === 0 && !root.working ? theme.c.dangerText : theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    ChoutesProgress {
                        visible: root.working
                        width: parent.width
                        height: 6
                        value: backend.taskProgress
                    }
                }
            }
        }
    }
}
