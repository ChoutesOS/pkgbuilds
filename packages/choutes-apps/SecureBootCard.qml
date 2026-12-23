/*
    Secure Boot of ChoutesOS, in the Secure Boot app (SecureBoot.qml): shim signed by Microsoft starts GRUB and the kernels
    signed with this computer's own key. Three steps: set up, enroll the key at the restart with
    the ChoutesOS password (shown on the Secure Boot page of the Help Center, not here), turn Secure
    Boot on in the firmware settings.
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
    // the request waiting in shim takes the ChoutesOS password (not an earlier one-time code)
    readonly property bool waiting: pending && sb.enroll_password === "fixed"
    // the computer restarted but the key still waits: the firmware started ChoutesOS without shim
    readonly property bool skipped: waiting && sb.skipped === "yes"
    // on: working; own: on with keys set up outside the Secure Boot app; blocked; enroll; turnOn; setup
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
                          ? qsTr("Secure Boot is on with keys that were set up outside this app. Sign new kernels the way you set it up.")
                        : sbCard.stage === "blocked"
                          ? (sbCard.sb.blocker === "encrypted_boot"
                             ? qsTr("The /boot folder is on an encrypted disk. The Secure Boot setup of ChoutesOS does not handle that yet.")
                             : sbCard.sb.blocker === "efi32"
                               ? qsTr("This computer has 32-bit UEFI firmware, which Secure Boot of ChoutesOS does not support.")
                               : qsTr("GRUB for UEFI is missing. Install the latest updates in Software first."))
                        : sbCard.stage === "setup"
                          ? qsTr("Some games and programs need Secure Boot. Set Up makes this computer's own signing key, signs GRUB and the kernels with it, and adds shim (signed by Microsoft) to start them. Your files and the current boot menu stay.")
                        : sbCard.stage === "enroll"
                          ? (sbCard.skipped
                             ? qsTr("The computer started without the blue screen, so the firmware skipped shim. Choose Fix Startup, then restart. If the blue screen still does not appear, open the boot menu while the computer starts (F11 on MSI, F12 or F8 on many others) and choose ChoutesOS.")
                             : sbCard.waiting
                             ? qsTr("Restart the computer. A blue screen (MokManager) appears: choose Enroll MOK, then Continue, then Yes, type the ChoutesOS password, and choose Reboot. The password and every step are in the Secure Boot guide.")
                             : qsTr("The key still has to be enrolled. Choose Ask Again, then restart and type the ChoutesOS password in MokManager. The password and every step are in the Secure Boot guide."))
                          : qsTr("The key is enrolled. Restart into the firmware settings, turn Secure Boot on (often under Security or Boot), save, and exit.")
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
                visible: sbCard.stage === "enroll" && sbCard.skipped
                primary: true
                label: qsTr("Fix Startup")
                glyph: "refresh"
                active: !sbCard.busy
                onActivated: backend.enrollSecureBootAgain()
            }
            ChoutesButton {
                visible: sbCard.stage === "enroll" && sbCard.waiting
                primary: !sbCard.skipped
                label: qsTr("Restart Now")
                glyph: "power"
                active: !sbCard.busy
                onActivated: backend.restartComputer()
            }
            ChoutesButton {
                visible: sbCard.stage === "enroll" && !sbCard.waiting
                primary: true
                label: qsTr("Ask Again")
                glyph: "refresh"
                active: !sbCard.busy
                onActivated: backend.enrollSecureBootAgain()
            }
            ChoutesButton {
                visible: sbCard.stage === "setup" || sbCard.stage === "enroll"
                label: qsTr("Secure Boot Guide")
                glyph: "help"
                onActivated: backend.openSecureBootGuide()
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
