/*
    On/off switch of the ChoutesOS applications (Software settings, pack 267).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: sw
    property bool checked: false
    property bool active: true
    signal toggled(bool value)

    implicitWidth: 44
    implicitHeight: 26
    opacity: active ? 1 : 0.5

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: sw.checked ? theme.c.accent : theme.c.track
        border.width: sw.checked ? 0 : 1
        border.color: area.containsMouse ? theme.c.accent : theme.c.checkBorder
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Rectangle {
        width: parent.height - 6
        height: width
        radius: width / 2
        y: 3
        x: sw.checked ? parent.width - width - 3 : 3
        color: "#FFFFFF"
        border.width: sw.checked ? 0 : 1
        border.color: theme.c.border
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        enabled: sw.active
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled(!sw.checked)
    }
}
