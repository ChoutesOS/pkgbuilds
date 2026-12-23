/*
    A slider of Settings (brightness, volume): a thin track in the accent colour and a round
    handle that grows under the pointer. Sends moved() while dragging and released() at the end.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: slider
    property real from: 0
    property real to: 100
    property real value: 50
    property bool showValue: true
    signal moved(real value)
    signal released(real value)

    implicitWidth: 220
    implicitHeight: 28
    readonly property real ratio: Math.max(0, Math.min(1, (value - from) / (to - from)))

    Text {
        id: number
        visible: slider.showValue
        width: 30
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.value)
        color: theme.c.textMuted
        font.pixelSize: 13
    }
    Item {
        id: track
        anchors.left: number.visible ? number.right : parent.left
        anchors.leftMargin: number.visible ? 14 : 8
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: 4
        Rectangle { anchors.fill: parent; radius: 2; color: theme.c.track }
        Rectangle { width: parent.width * slider.ratio; height: parent.height; radius: 2; color: theme.c.accent }
        Rectangle {
            id: handle
            x: parent.width * slider.ratio - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: area.pressed || area.containsMouse ? 18 : 14
            height: width
            radius: width / 2
            color: theme.c.accent
            border.width: 3
            border.color: theme.c.surface
            Behavior on width { SpringAnimation { spring: 5; damping: 0.55; epsilon: 0.2 } }
        }
    }
    MouseArea {
        id: area
        anchors.fill: track
        anchors.margins: -12
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function pick(x) {
            const r = Math.max(0, Math.min(1, (x - 12) / track.width));
            slider.value = slider.from + r * (slider.to - slider.from);
            slider.moved(slider.value);
        }
        onPressed: (mouse) => pick(mouse.x)
        onPositionChanged: (mouse) => { if (pressed) pick(mouse.x) }
        onReleased: slider.released(slider.value)
    }
}
