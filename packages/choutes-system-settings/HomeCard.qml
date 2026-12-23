/*
    A card of the Home page of Settings: the icon in its accent square, a title and a line, with
    the rust-glass light under the pointer and a small spring when it is pressed.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: card
    property string glyph: "settings"
    property string title: ""
    property string subtitle: ""
    signal clicked()

    height: 86
    radius: 8
    color: area.containsMouse ? theme.c.surfaceHover : theme.c.surface
    border.width: 1
    border.color: area.containsMouse ? theme.c.borderStrong : theme.c.border
    Behavior on color { ColorAnimation { duration: 120 } }
    scale: area.pressed ? 0.98 : 1
    Behavior on scale { SpringAnimation { spring: 5; damping: 0.55; epsilon: 0.002 } }

    SettingsSheen { radius: card.radius; hovered: area.containsMouse; pointerX: area.mouseX; pointerY: area.mouseY }
    SettingsTile {
        id: tile
        glyph: card.glyph
        size: 34
        x: 16
        anchors.verticalCenter: parent.verticalCenter
    }
    Column {
        anchors.left: tile.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Text { width: parent.width; text: card.title; color: theme.c.text; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Text { width: parent.width; text: card.subtitle; color: theme.c.textMuted; font.pixelSize: 12; elide: Text.ElideRight }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }
}
