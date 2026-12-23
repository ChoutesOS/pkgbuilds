/*
    Small label of the ChoutesOS applications ("Recommended", "In use").
    tone: accent, success, warning, danger, or neutral.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: badge
    property string text
    property string tone: "accent"

    implicitWidth: label.implicitWidth + 18
    implicitHeight: 22
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: badge.tone === "success" ? theme.c.successSoft
         : badge.tone === "warning" ? theme.c.warningSoft
         : badge.tone === "danger" ? theme.c.dangerSoft
         : badge.tone === "neutral" ? theme.c.surfaceAlt
         : theme.c.accentSoft

    Text {
        id: label
        anchors.centerIn: parent
        text: badge.text
        color: badge.tone === "success" ? theme.c.successText
             : badge.tone === "warning" ? theme.c.warningText
             : badge.tone === "danger" ? theme.c.dangerText
             : badge.tone === "neutral" ? theme.c.textMuted
             : theme.c.accentText
        font.family: "Inter"
        font.pixelSize: 11
        font.weight: Font.DemiBold
    }
}
