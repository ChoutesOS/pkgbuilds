// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted for ChoutesOS from the administrator prompt by techoraye.
// Yes and No: 200 x 32, round corners; Yes is filled with the accent.
import QtQuick
import QtQuick.Templates as T

T.Button {
    id: button

    property bool accent: false
    // PAM is checking: a spinner in place of the word
    property bool busy: false

    implicitWidth: 200
    implicitHeight: 32
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true

    Accessible.role: Accessible.Button
    Accessible.name: text

    Keys.onSpacePressed: clicked()

    contentItem: Text {
        text: button.busy ? "" : button.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: button.accent ? ChoutesPalette.textOnAccent : ChoutesPalette.text
        opacity: button.enabled ? 1 : 0.5
        font.family: ChoutesPalette.family
        font.pixelSize: Math.round(14 * ChoutesPalette.textScale)
        font.weight: button.accent ? Font.DemiBold : Font.Normal
    }

    Spinner {
        anchors.centerIn: parent
        size: 18
        visible: button.busy
    }

    background: Rectangle {
        radius: ChoutesPalette.controlRadius
        // busy: a quiet fill, so the violet spinner shows
        color: button.busy ? "#1af1f0f4"
               : button.accent
               ? (button.pressed ? ChoutesPalette.accentPressed
                                 : button.hovered ? ChoutesPalette.accentHover : ChoutesPalette.accent)
               : (button.pressed ? ChoutesPalette.pressFill
                                 : button.hovered ? "#24f1f0f4" : "#1af1f0f4")
        opacity: button.enabled || button.busy ? 1 : 0.5
        border.width: button.visualFocus ? ChoutesPalette.focusWidth : (button.accent ? 0 : 1)
        border.color: button.visualFocus ? ChoutesPalette.focus : "#14f1f0f4"
    }
}
