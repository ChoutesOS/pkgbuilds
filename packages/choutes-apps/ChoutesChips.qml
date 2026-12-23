/*
    The parts of a ChoutesOS tool as a row of chips, in place of its navigation pane when the tool
    is a page of Settings (backend.embedded): Settings already has its own menu on the left.
    sections: [{label, glyph}]; current: the part shown; chosen(index) when one is clicked.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Flow {
    id: chips
    property var sections: []
    property int current: 0
    signal chosen(int index)
    spacing: 8
    visible: sections.length > 1

    Repeater {
        model: chips.sections
        delegate: Rectangle {
            id: chip
            required property var modelData
            required property int index
            readonly property bool chosen: chips.current === index
            width: chipRow.width + 24
            height: 32
            radius: 16
            color: chosen ? theme.c.accentSoft : chipHover.hovered ? theme.c.surfaceHover : theme.c.surface
            border.width: 1
            border.color: chosen ? theme.c.accent : theme.c.border
            Behavior on color { ColorAnimation { duration: 167 } }
            Row {
                id: chipRow
                anchors.centerIn: parent
                spacing: 6
                ChoutesGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    name: chip.modelData.glyph || "dot"
                    size: 15
                    lineWidth: 1.8
                    color: chip.chosen ? theme.c.accentText : theme.c.textMuted
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.modelData.label
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: chip.chosen ? Font.DemiBold : Font.Normal
                }
            }
            HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: chips.chosen(chip.index) }
        }
    }
}
