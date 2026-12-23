/*
    Secure Boot of ChoutesOS, a page of Settings (Settings > Privacy & security > Secure Boot):
    shim signed by Microsoft starts GRUB and the kernels signed with this computer's own key.
    Three steps: set up, enroll the key at the restart with the ChoutesOS password (shown on the
    Secure Boot page of the Help Center), turn Secure Boot on in the firmware settings.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window

Window {
    id: root
    width: 960
    height: 680
    minimumWidth: 780
    minimumHeight: 520
    visible: true
    color: theme.c.sidebar
    title: qsTr("Secure Boot")

    ChoutesBackdrop { }

    readonly property var sb: JSON.parse(backend.secureBootInfo || "{}")
    readonly property bool known: sb.uefi !== undefined
    readonly property bool working: backend.task === "secureboot"

    ChoutesFrame {
        id: frame
        appName: qsTr("Secure Boot")
        appGlyph: "shield"
        settings: false
        subtitle: qsTr("Starts only software signed by Microsoft and by this computer's own key, for games and programs that need Secure Boot.")
        sections: [{ label: qsTr("Secure Boot"), glyph: "shield", target: content }]

        Column {
            id: content
            width: parent.width
            spacing: 18

            SecureBootCard {
                width: parent.width
                busy: backend.task !== "" && !root.working
            }

            // No card: a computer without UEFI, or Secure Boot is not set up by ChoutesOS here.
            Rectangle {
                width: parent.width
                visible: root.known && (root.sb.uefi !== "yes" || root.sb.missing === "yes")
                height: visible ? noneCol.implicitHeight + 32 : 0
                radius: 16
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: noneCol
                    x: 18; y: 16
                    width: parent.width - 36
                    spacing: 6
                    Text {
                        text: root.sb.missing === "yes" ? qsTr("Secure Boot tools are not installed") : qsTr("This computer starts in legacy mode")
                        color: theme.c.text
                        font.family: "Inter"; font.pixelSize: 14; font.weight: Font.Medium
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: root.sb.missing === "yes"
                            ? qsTr("Install the latest updates in Settings > Updates, then open this page again.")
                            : qsTr("Secure Boot needs a computer that starts with UEFI. ChoutesOS works the same without it.")
                        color: theme.c.textMuted
                        font.family: "Inter"; font.pixelSize: 12
                    }
                }
            }

            Text {
                visible: !root.known
                text: qsTr("Reading the Secure Boot state…")
                color: theme.c.textMuted
                font.family: "Inter"; font.pixelSize: 13
            }

            // What the last step did, or what it does now.
            Rectangle {
                width: parent.width
                visible: root.working || backend.taskResult !== ""
                height: visible ? taskCol.implicitHeight + 32 : 0
                radius: 16
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: taskCol
                    x: 18; y: 16
                    width: parent.width - 36
                    spacing: 10
                    Text {
                        width: parent.width
                        text: root.working ? backend.taskStatus : backend.taskResult.replace(/^(ok|error): /, "")
                        color: backend.taskResult.indexOf("error") === 0 && !root.working ? theme.c.dangerText : theme.c.text
                        font.family: "Inter"; font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    ChoutesProgress {
                        visible: root.working
                        width: parent.width
                    }
                }
            }
        }
    }
}
