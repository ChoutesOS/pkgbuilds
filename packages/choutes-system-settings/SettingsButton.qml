/*
    A button of Settings: plain (grey) or in the accent colour, with the rust-glass light.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: button
    property string text: ""
    property string glyph: ""
    property bool primary: false
    signal clicked()

    implicitWidth: content.implicitWidth + 28
    implicitHeight: 32
    radius: 6
    color: primary ? (area.pressed ? theme.c.accentPressed : area.containsMouse ? theme.c.accentHover : theme.c.accent)
                   : (area.pressed ? theme.c.btnPressed : area.containsMouse ? theme.c.btnHover : theme.c.btnBg)
    border.width: primary ? 0 : 1
    border.color: theme.c.btnBorder
    opacity: enabled ? 1 : 0.5
    Behavior on color { ColorAnimation { duration: 120 } }
    scale: area.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }

    SettingsSheen { radius: button.radius; hovered: area.containsMouse; pointerX: area.mouseX; pointerY: area.mouseY }
    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        SettingsGlyph {
            visible: button.glyph !== ""
            name: button.glyph
            size: 15
            color: button.primary ? theme.c.onAccent : theme.c.text
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: button.text
            color: button.primary ? theme.c.onAccent : theme.c.text
            font.pixelSize: 13
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
