/*
    A small picture of ChoutesOS Dark or ChoutesOS Light (a window on the desktop); pressing it
    switches the whole desktop to that look. The one in use has an accent frame.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: preview
    property bool dark: true
    readonly property bool current: theme.dark === dark
    height: 66 + 20

    Rectangle {
        id: frame
        width: parent.width
        height: parent.height - 20
        radius: 8
        color: preview.dark ? "#141318" : "#E9E8EE"
        border.width: preview.current ? 2 : 1
        border.color: preview.current ? theme.c.accent : area.containsMouse ? theme.c.borderStrong : theme.c.border
        scale: area.pressed ? 0.97 : 1
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.55; epsilon: 0.002 } }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.62; height: parent.height * 0.56; radius: 4
            color: preview.dark ? "#232228" : "#FFFFFF"
            border.width: 1; border.color: preview.dark ? "#3F3E46" : "#CFCDD5"
            Rectangle { x: 6; y: 6; width: parent.width * 0.4; height: 3; radius: 1.5; color: theme.c.accent }
            Rectangle { x: 6; y: 13; width: parent.width * 0.6; height: 3; radius: 1.5; color: preview.dark ? "#3F3E46" : "#CFCDD5" }
        }
        Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.5; height: 5; radius: 2.5; color: preview.dark ? "#2D2C33" : "#FFFFFF" }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        text: preview.dark ? qsTr("ChoutesOS Dark") : qsTr("ChoutesOS Light")
        color: theme.c.text
        font.pixelSize: 12
        font.weight: preview.current ? Font.DemiBold : Font.Normal
    }
    MouseArea {
        id: area
        anchors.fill: frame
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: backend.setScheme(preview.dark ? "dark" : "light")
    }
}
