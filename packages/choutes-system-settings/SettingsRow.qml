/*
    One row of a Settings page, as in Raye Settings: a card with a small icon, a title, a line
    under it, and on the right a control (put it inside the row) or an arrow when the row opens
    something. The light of rust-glass follows the pointer on rows that can be pressed.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: row
    property string glyph: ""
    property string title: ""
    property string subtitle: ""
    property bool clickable: false     // the whole row opens something (an arrow shows)
    property bool external: false      // ... in another window (the arrow points out)
    property bool dim: false
    property real indent: 0
    default property alias control: slot.data
    signal clicked()

    width: parent ? parent.width : 600
    height: Math.max(subtitle === "" ? 54 : 66, slot.childrenRect.height + 24)
    radius: 6
    color: area.containsMouse && clickable ? theme.c.surfaceHover : theme.c.surface
    border.width: 1
    border.color: theme.c.border
    opacity: dim ? 0.55 : 1
    Behavior on color { ColorAnimation { duration: 120 } }

    SettingsSheen {
        radius: row.radius
        visible: row.clickable
        hovered: area.containsMouse
        pointerX: area.mouseX
        pointerY: area.mouseY
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: row.clickable
        enabled: row.clickable
        cursorShape: row.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: row.clicked()
    }
    SettingsGlyph {
        id: icon
        visible: row.glyph !== ""
        name: row.glyph
        size: 18
        color: theme.c.textMuted
        anchors.left: parent.left
        anchors.leftMargin: 18 + row.indent
        anchors.verticalCenter: parent.verticalCenter
    }
    Column {
        anchors.left: parent.left
        anchors.leftMargin: (row.glyph !== "" ? 52 : 18) + row.indent
        anchors.right: slot.left
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text {
            width: parent.width
            text: row.title
            color: theme.c.text
            font.pixelSize: 14
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: row.subtitle !== ""
            text: row.subtitle
            color: theme.c.textMuted
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }
    Row {
        id: slot
        anchors.right: arrow.visible ? arrow.left : parent.right
        anchors.rightMargin: arrow.visible ? 12 : 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
    }
    SettingsGlyph {
        id: arrow
        visible: row.clickable
        name: row.external ? "external" : "chevronRight"
        size: 16
        color: theme.c.textFaint
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        // Rust-glass: the arrow moves a little towards where the row goes.
        transform: Translate { x: area.containsMouse && !row.external ? 3 : 0
            Behavior on x { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } } }
    }
}
