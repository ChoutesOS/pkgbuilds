/*
    Battery icon of the ChoutesOS login screen: the outline, the level, and a bolt when plugged in.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Shapes

Item {
    id: icon
    property real size: 22
    property int percent: 100
    property bool charging: false
    property color color: "#FFFFFF"
    property color accent: "#9660F8"
    width: size
    height: size

    Rectangle {
        id: body
        anchors.verticalCenter: parent.verticalCenter
        x: icon.size * 0.04
        width: icon.size * 0.82
        height: icon.size * 0.48
        radius: icon.size * 0.11
        color: "transparent"
        border.width: Math.max(1.5, icon.size * 0.085)
        border.color: icon.color
        Rectangle {
            readonly property real inset: body.border.width + Math.max(1, icon.size * 0.05)
            x: inset
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 2 * inset
            width: Math.max(0, (parent.width - 2 * inset) * Math.max(0, Math.min(100, icon.percent)) / 100)
            radius: Math.max(1, icon.size * 0.04)
            color: icon.percent <= 15 && !icon.charging ? "#FF8A99" : icon.color
        }
    }
    Rectangle {
        anchors.left: body.right
        anchors.leftMargin: icon.size * 0.03
        anchors.verticalCenter: parent.verticalCenter
        width: icon.size * 0.07
        height: icon.size * 0.2
        radius: width / 2
        color: icon.color
    }
    Shape {
        visible: icon.charging
        anchors.centerIn: body
        width: icon.size * 0.42
        height: icon.size * 0.62
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: icon.accent
            strokeColor: icon.color
            strokeWidth: Math.max(1, icon.size * 0.04)
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                readonly property real w: icon.size * 0.42
                readonly property real h: icon.size * 0.62
                path: "M " + (0.62 * w) + " 0 L 0 " + (0.58 * h) + " L " + (0.45 * w) + " " + (0.58 * h)
                    + " L " + (0.35 * w) + " " + h + " L " + w + " " + (0.4 * h) + " L " + (0.55 * w) + " " + (0.4 * h) + " Z"
            }
        }
    }
}
