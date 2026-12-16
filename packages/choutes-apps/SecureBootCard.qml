/*
    Secure Boot of ChoutesOS, in Software: shim signed by Microsoft starts GRUB and the kernels
    signed with this computer's own key. Three steps: set up, enroll the key at the restart with
    the one-time code, turn Secure Boot on in the firmware settings.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: sbCard
    // true while another task (an update, an install) runs
    property bool busy: false
    readonly property var sb: JSON.parse(backend.secureBootInfo || "{}")
    readonly property bool known: sb.uefi !== undefined
    readonly property bool isOn: sb.secureboot === "on"
    readonly property bool prepared: sb.prepared === "yes"
    readonly property bool enrolled: sb.key === "enrolled"
    readonly property bool pending: sb.key === "pending"
    // on: working; own: on with keys set up outside Software; blocked; enroll; turnOn; setup
    readonly property string stage: !known ? "" : sb.uefi !== "yes" ? "bios"
        : (isOn && prepared && enrolled) ? "on"
        : (isOn && !prepared) ? "own"
        : (sb.blocker || "") !== "" ? "blocked"
        : !prepared ? "setup"
        : !enrolled ? "enroll" : "turnOn"
    visible: known && stage !== "bios" && sb.missing !== "yes"
    height: visible ? sbColumn.implicitHeight + 36 : 0
    radius: 16
    color: theme.c.surface
    border.width: 1
    border.color: stage === "on" ? theme.c.successBorder : theme.c.border
    Component.onCompleted: backend.refreshSecureBoot()
    Connections {
        target: backend
        function onTaskChanged() { if (backend.task === "" && backend.taskResult !== "") backend.refreshSecureBoot(); }
    }

    Column {
        id: sbColumn
        x: 18
        y: 18
        width: parent.width - 36
        spacing: 12
        Row {
            spacing: 14
            width: parent.width
            ChoutesIconTile { size: 44; glyph: "shield"; tone: sbCard.stage === "on" ? "success" : "neutral" }
            Column {
                width: parent.width - 58
                spacing: 4
                Row {
                    spacing: 10
                    Text {
                        text: qsTr("Secure Boot")
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    ChoutesBadge {
                        text: sbCard.stage === "on" ? qsTr("On")
                            : sbCard.stage === "own" ? qsTr("On, own keys")
                            : sbCard.stage === "enroll" ? qsTr("Step 2 of 3")
                            : sbCard.stage === "turnOn" ? qsTr("Step 3 of 3")
                            : qsTr("Off")
                        tone: sbCard.stage === "on" || sbCard.stage === "own" ? "success" : "neutral"
                    }
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 12
                    text: sbCard.stage === "on"
                          ? qsTr("ChoutesOS starts with Secure Boot on. After every update the new kernels are signed with this computer's key, so they keep starting.")
                        : sbCard.stage === "own"
                          ? qsTr("Secure Boot is on with keys that were set up outside Software. Sign new kernels the way you set it up.")
                        : sbCard.stage === "blocked"
                          ? (sbCard.sb.blocker === "encrypted_boot"
                             ? qsTr("The /boot folder is on an encrypted disk. The Secure Boot setup of Software does not handle that yet.")
                             : sbCard.sb.blocker === "efi32"
                               ? qsTr("This computer has 32-bit UEFI firmware, which Secure Boot of ChoutesOS does not support.")
                               : qsTr("GRUB for UEFI is missing. Install the latest updates in Software first."))
                        : sbCard.stage === "setup"
                          ? qsTr("Some games and programs need Secure Boot. Set Up makes this computer's own signing key, signs GRUB and the kernels with it, and adds shim (signed by Microsoft) to start them. Your files and the current boot menu stay.")
                        : sbCard.stage === "enroll"
                          ? qsTr("Restart the computer. A blue screen (MokManager) appears: choose Enroll MOK, then Continue, then Yes, type the code below, and choose Reboot.")
                          : qsTr("The key is enrolled. Restart into the firmware settings, turn Secure Boot on (often under Security or Boot), save, and exit.")
                }
            }
        }

        // The one-time code that MokManager asks for (shown after Set Up or Get the Code in this window).
        Rectangle {
            visible: sbCard.stage === "enroll" && (sbCard.sb.code || "") !== ""
            width: parent.width
            height: visible ? codeColumn.implicitHeight + 24 : 0
            radius: 12
            color: theme.c.accentSoft
            border.width: 1
            border.color: theme.c.accentSoftBorder
            Column {
                id: codeColumn
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 28
                spacing: 4
                Text {
                    text: qsTr("Code for MokManager. Write it down before you restart.")
                    color: theme.c.accentText
                    font.family: "Inter"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    width: parent.width
                }
                Text {
                    text: (sbCard.sb.code || "").replace(/(\d{4})(\d{4})/, "$1 $2")
                    color: theme.c.text
                    font.family: "JetBrains Mono"
                    font.pixelSize: 26
                    font.weight: Font.Bold
                    font.letterSpacing: 3
                }
                Text {
                    text: qsTr("Type it without the space.")
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 11
                }
            }
        }

        Row {
            spacing: 10
            visible: sbCard.stage === "setup" || sbCard.stage === "enroll" || sbCard.stage === "turnOn"
            ChoutesButton {
                visible: sbCard.stage === "setup"
                primary: true
                label: qsTr("Set Up Secure Boot")
                glyph: "shield"
                active: !sbCard.busy
                onActivated: backend.setupSecureBoot()
            }
            ChoutesButton {
                visible: sbCard.stage === "enroll" && (sbCard.sb.code || "") !== ""
                primary: true
                label: qsTr("Restart Now")
                glyph: "power"
                active: !sbCard.busy
                onActivated: backend.restartComputer()
            }
            ChoutesButton {
                visible: sbCard.stage === "enroll"
                primary: (sbCard.sb.code || "") === ""
                label: (sbCard.sb.code || "") === "" ? qsTr("Get the Code") : qsTr("New Code")
                glyph: "refresh"
                active: !sbCard.busy
                onActivated: backend.newSecureBootCode()
            }
            ChoutesButton {
                visible: sbCard.stage === "turnOn"
                primary: true
                label: qsTr("Open Firmware Settings")
                glyph: "settings"
                active: !sbCard.busy
                onActivated: backend.firmwareSettings()
            }
            ChoutesButton {
                visible: sbCard.prepared && !sbCard.isOn
                label: qsTr("Undo")
                active: !sbCard.busy
                onActivated: backend.undoSecureBoot()
            }
        }
    }
}
