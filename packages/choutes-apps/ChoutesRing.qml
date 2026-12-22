/*
    Progress ring of the ChoutesOS applications (Software, pack 267). value 0..1 fills the ring
    clockwise from the top; with value < 0 a short arc turns while the work runs and its length is
    not known yet.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: ring
    property real value: -1
    property real lineWidth: 3
    property color color: theme.c.accent
    property color trackColor: theme.c.track

    implicitWidth: 22
    implicitHeight: 22

    Canvas {
        id: canvas
        anchors.fill: parent
        property real shown: ring.value < 0 ? 0.28 : Math.max(0, Math.min(1, ring.value))
        Behavior on shown { enabled: ring.value >= 0; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        onShownChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            var r = Math.min(width, height) / 2 - ring.lineWidth / 2;
            if (r <= 0)
                return;
            c.lineWidth = ring.lineWidth;
            c.lineCap = "round";
            c.strokeStyle = ring.trackColor;
            c.beginPath();
            c.arc(width / 2, height / 2, r, 0, 2 * Math.PI);
            c.stroke();
            if (shown > 0) {
                c.strokeStyle = ring.color;
                c.beginPath();
                c.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * shown);
                c.stroke();
            }
        }
        Component.onCompleted: requestPaint()
    }
    // The turning arc while the length of the work is not known.
    RotationAnimator {
        target: canvas
        from: 0
        to: 360
        duration: 1100
        loops: Animation.Infinite
        running: ring.visible && ring.value < 0
        onRunningChanged: if (!running) canvas.rotation = 0
    }
    onColorChanged: canvas.requestPaint()
    onTrackColorChanged: canvas.requestPaint()
    onValueChanged: canvas.requestPaint()
}
