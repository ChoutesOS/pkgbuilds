/*
    On/off switch of the ChoutesOS applications (Software settings, pack 267). Since 5.5.14 the
    switch of rust-glass: a capsule that fills with the accent, and a white drop of glass as its
    knob, which stretches while pressed and springs to the other side.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: sw
    property bool checked: false
    property bool active: true
    signal toggled(bool value)

    implicitWidth: 46
    implicitHeight: 26
    opacity: active ? 1 : 0.5

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: sw.checked ? (area.containsMouse ? theme.c.accentHover : theme.c.accent) : theme.c.track
        border.width: 1
        border.color: sw.checked ? Qt.lighter(theme.c.accent, 1.25) : theme.c.border
        Behavior on color { ColorAnimation { duration: 180 } }
    }
    Rectangle {
        id: knob
        readonly property real rest: sw.height - 6
        height: rest
        width: area.pressed ? rest + 8 : rest
        radius: height / 2
        y: 3
        x: sw.checked ? sw.width - width - 3 : 3
        color: "#FFFFFF"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.08)
        Behavior on width { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.3 : 1; epsilon: 0.1 } }
        // rust-glass toggle spring (0.32 s, damping 0.80), with a small overshoot.
        Behavior on x { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.32 : 1; epsilon: 0.25 } }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: "#00000000" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.1) }
            }
        }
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
