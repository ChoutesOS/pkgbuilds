// SPDX-License-Identifier: GPL-3.0-or-later
// The ChoutesOS password prompt: what asks, who answers, the password.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window

Window {
    id: win
    width: 440
    height: card.implicitHeight
    minimumWidth: 440
    maximumWidth: 440
    minimumHeight: card.implicitHeight
    maximumHeight: card.implicitHeight
    visible: true
    title: "Authentication required"
    flags: Qt.Dialog | Qt.WindowStaysOnTopHint
    color: "#16131f"

    readonly property color accent: "#9660F8"
    readonly property color textColor: "#f2effa"
    readonly property color dim: "#a9a2bd"

    Connections {
        target: agent
        function onCloseRequested() { win.close() }
    }
    onClosing: agent.cancel()
    Component.onCompleted: { requestActivate(); field.forceActiveFocus() }

    ColumnLayout {
        id: card
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 14

        Item { Layout.preferredHeight: 10 }

        RowLayout {
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 14
            Rectangle {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                radius: 12
                gradient: Gradient {
                    GradientStop { position: 0; color: "#b48cff" }
                    GradientStop { position: 1; color: win.accent }
                }
                // a padlock, drawn: the agent loads no icon theme
                Rectangle {
                    x: 15; y: 9; width: 14; height: 14; radius: 7
                    color: "transparent"; border.color: "white"; border.width: 3
                }
                Rectangle { x: 11; y: 18; width: 22; height: 16; radius: 4; color: "white" }
            }
            ColumnLayout {
                spacing: 2
                Text {
                    text: "Authentication required"
                    color: win.textColor
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                }
                Text {
                    text: "ChoutesOS"
                    color: win.dim
                    font.pixelSize: 12
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            text: agent.message
            color: win.textColor
            wrapMode: Text.Wrap
            font.pixelSize: 14
        }

        Text {
            Layout.leftMargin: 24
            text: "Password for " + agent.user
            color: win.dim
            font.pixelSize: 12
        }

        TextField {
            id: field
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            echoMode: TextInput.Password
            enabled: !agent.busy
            color: win.textColor
            placeholderText: "Password"
            placeholderTextColor: "#6f6884"
            font.pixelSize: 14
            padding: 10
            background: Rectangle {
                radius: 10
                color: "#221d30"
                border.width: field.activeFocus ? 2 : 1
                border.color: field.activeFocus ? win.accent : "#3a3350"
            }
            onAccepted: if (text.length > 0) { agent.submit(text); text = "" }
        }

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            visible: agent.error !== ""
            text: agent.error
            color: "#ff8a8a"
            wrapMode: Text.Wrap
            font.pixelSize: 12
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 10
            Item { Layout.fillWidth: true }
            Button {
                id: cancelButton
                text: "Cancel"
                onClicked: agent.cancel()
                contentItem: Text { text: cancelButton.text; color: win.textColor; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter }
                background: Rectangle { implicitWidth: 100; implicitHeight: 38; radius: 10; color: cancelButton.down ? "#2e2840" : "#262035" }
            }
            Button {
                id: okButton
                text: agent.busy ? "Checking…" : "Authenticate"
                enabled: !agent.busy && field.text.length > 0
                onClicked: { agent.submit(field.text); field.text = "" }
                contentItem: Text { text: okButton.text; color: "white"; font.pixelSize: 14; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; opacity: okButton.enabled ? 1 : 0.6 }
                background: Rectangle { implicitWidth: 130; implicitHeight: 38; radius: 10; color: okButton.down ? Qt.darker(win.accent, 1.2) : win.accent }
            }
        }

        Item { Layout.preferredHeight: 10 }
    }
}
