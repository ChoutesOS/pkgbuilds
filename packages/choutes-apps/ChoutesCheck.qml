/*
    Check box of the ChoutesOS applications; the check mark grows in when it is turned on.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: check
    property bool checked: false
    property string label
    property bool active: true
    signal toggled(bool value)

    implicitWidth: box.width + (check.label !== "" ? 10 + text.implicitWidth : 0)
    implicitHeight: Math.max(20, text.implicitHeight)
    opacity: active ? 1 : 0.5

    Rectangle {
        id: box
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        radius: 4
        color: check.checked ? theme.c.accent : "transparent"
        border.width: check.checked ? 0 : 1.5
        border.color: area.containsMouse ? theme.c.accent : theme.c.checkBorder
        Behavior on color { ColorAnimation { duration: 140 } }

        Canvas {
            id: mark
            anchors.fill: parent
            opacity: check.checked ? 1 : 0
            scale: check.checked ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: 140 } }
            // rust-glass checkbox spring (0.32 s, damping 0.62).
            Behavior on scale { SpringAnimation { spring: theme.glass ? 6 : 30; damping: theme.glass ? 0.3 : 1; epsilon: 0.002 } }
            onPaint: {
                var c = getContext("2d");
                c.reset();
                c.strokeStyle = "#FFFFFF";
                c.lineWidth = 2.2;
                c.lineCap = "round";
                c.lineJoin = "round";
                c.beginPath();
                c.moveTo(5.5, 10.5);
                c.lineTo(8.7, 13.7);
                c.lineTo(14.8, 6.8);
                c.stroke();
            }
            Component.onCompleted: requestPaint()
        }
    }
    Text {
        id: text
        anchors.left: box.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: check.label !== ""
        text: check.label
        color: theme.c.text
        font.family: "Inter"
        font.pixelSize: 13
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: check.active
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            check.checked = !check.checked;
            check.toggled(check.checked);
        }
    }
}
