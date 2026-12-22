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

    implicitWidth: 40
    implicitHeight: 20
    opacity: active ? 1 : 0.5

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: sw.checked ? (area.containsMouse ? theme.c.accentHover : theme.c.accent) : "transparent"
        border.width: sw.checked ? 0 : 1
        border.color: theme.c.checkBorder
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Rectangle {
        // Fluent: a small knob that grows on hover and when on.
        width: sw.checked || area.containsMouse ? 14 : 12
        height: width
        radius: width / 2
        y: (parent.height - height) / 2
        x: sw.checked ? parent.width - width - 3 : 4
        color: sw.checked ? theme.c.onAccent : theme.c.textMuted
        Behavior on width { SpringAnimation { spring: 6; damping: 0.5; epsilon: 0.1 } }
        // rust-glass toggle spring (0.32 s, damping 0.80).
        Behavior on x { SpringAnimation { spring: 6; damping: 0.5; epsilon: 0.25 } }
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
