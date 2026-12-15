/*
    Progress bar of the ChoutesOS applications. With value < 0 it is indeterminate: a short
    bar moves from left to right while the work runs.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: bar
    property real value: -1
    property real phase: 0

    implicitWidth: 200
    implicitHeight: 6
    radius: height / 2
    color: theme.c.track
    clip: true

    Rectangle {
        height: parent.height
        radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: theme.c.accentHover }
            GradientStop { position: 1.0; color: theme.c.accentDeep }
        }
        width: bar.value < 0 ? bar.width * 0.32 : bar.width * Math.max(0, Math.min(1, bar.value))
        x: bar.value < 0 ? (bar.phase * 1.32 - 0.32) * bar.width : 0
        Behavior on width { enabled: bar.value >= 0; NumberAnimation { duration: 200 } }
    }

    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 1400
        loops: Animation.Infinite
        easing.type: Easing.InOutQuad
        running: bar.visible && bar.value < 0
    }
}
