/*
    Name of a button of the ChoutesOS login screen, shown above the button while the pointer
    is on it.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: tip
    property string text
    property bool shown: false
    property real unit: 1
    property color ink: "#F4F2FA"
    property color fill: "#F2161320"
    property color edge: "#26FFFFFF"

    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
    y: tip.shown ? -height - Math.round(10 * tip.unit) : -height - Math.round(4 * tip.unit)
    width: label.implicitWidth + Math.round(20 * tip.unit)
    height: Math.round(28 * tip.unit)
    radius: Math.round(8 * tip.unit)
    color: tip.fill
    border.width: 1
    border.color: tip.edge
    opacity: tip.shown && tip.text !== "" ? 1 : 0
    visible: opacity > 0
    z: 20
    Behavior on opacity { NumberAnimation { duration: 140 } }
    Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Text {
        id: label
        anchors.centerIn: parent
        text: tip.text
        color: tip.ink
        font.family: "Inter"
        font.pixelSize: Math.max(9, Math.round(12 * tip.unit))
        font.weight: Font.Medium
    }
}
