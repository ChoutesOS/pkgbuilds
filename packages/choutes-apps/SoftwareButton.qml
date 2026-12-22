/*
    Button of the ChoutesOS applications, in the calm style of the Raye Linux applications
    (Fluent): 32 px high, small corners, the ChoutesOS purple only on the main button. It moves
    like rust-glass: a spring when pressed, and a light that follows the pointer. "glyph" names
    a ChoutesOS line icon (ChoutesGlyph.qml).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: btn
    property string label
    property string glyph
    property bool primary: false
    property bool active: true
    property bool compact: false
    // A progress ring instead of the line icon while its work runs (Software).
    property bool ring: false
    property real ringValue: -1
    signal activated()

    implicitWidth: Math.max(compact ? 64 : 88, row.implicitWidth + (compact ? 20 : 28))
    implicitHeight: compact ? 30 : 34
    width: implicitWidth
    height: implicitHeight
    radius: 6
    opacity: active || ring ? 1 : 0.45
    // rust-glass PRESS spring: down quickly, back with a small bounce.
    scale: area.pressed ? 0.96 : 1
    color: btn.primary
           ? (area.pressed ? theme.c.accentPressed : area.containsMouse && btn.active ? theme.c.accentHover : theme.c.accent)
           : (area.pressed ? theme.c.btnPressed : area.containsMouse && btn.active ? theme.c.btnHover : theme.c.btnBg)
    border.width: btn.primary ? 0 : 1
    border.color: theme.c.btnBorder

    Behavior on color { ColorAnimation { duration: 167; easing.type: Easing.OutQuint } }
    Behavior on scale { SpringAnimation { spring: 6; damping: 0.38; epsilon: 0.002 } }
    Behavior on opacity { NumberAnimation { duration: 167 } }

    ChoutesSheen {
        radius: btn.radius
        hovered: area.containsMouse && btn.active
        pointerX: area.mouseX
        pointerY: area.mouseY
        rim: btn.primary
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        ChoutesRing {
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.ring
            width: btn.compact ? 14 : 16
            height: width
            lineWidth: 2.2
            value: btn.ringValue
            color: btn.primary ? theme.c.onAccent : theme.c.accent
            trackColor: btn.primary ? Qt.rgba(1, 1, 1, 0.3) : theme.c.track
        }
        ChoutesGlyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.glyph !== "" && !btn.ring
            name: btn.glyph
            size: btn.compact ? 14 : 16
            lineWidth: 1.8
            color: btn.primary ? theme.c.onAccent : theme.c.text
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: btn.label
            color: btn.primary ? theme.c.onAccent : theme.c.text
            font.family: "Inter"
            font.pixelSize: btn.compact ? 12 : 13
            font.weight: btn.primary ? Font.DemiBold : Font.Medium
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.active
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.activated()
    }
}
