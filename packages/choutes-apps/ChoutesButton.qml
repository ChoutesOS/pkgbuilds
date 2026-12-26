/*
    Button of the ChoutesOS applications since 5.5.14: a capsule of rust-glass glass. The main
    button is lit ChoutesOS purple, the others clear glass with a rim of light. Pressed, it
    squashes like a drop and springs back; a light follows the pointer over it. "glyph" names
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

    implicitWidth: Math.max(compact ? 64 : 92, row.implicitWidth + (compact ? 24 : 34))
    implicitHeight: compact ? 30 : 36
    width: implicitWidth
    height: implicitHeight
    radius: theme.windows10 ? 0 : height / 2
    opacity: active || ring ? 1 : 0.45
    color: btn.primary
           ? (area.pressed ? theme.c.accentPressed : area.containsMouse && btn.active ? theme.c.accentHover : theme.c.accent)
           : (area.pressed ? theme.c.btnPressed : area.containsMouse && btn.active ? theme.c.btnHover : theme.c.btnBg)
    border.width: 1
    border.color: btn.primary ? Qt.lighter(theme.c.accent, 1.25) : theme.c.btnBorder
    // rust-glass: a drop pressed flat grows wider and lower, then springs back.
    transform: Scale {
        origin.x: btn.width / 2
        origin.y: btn.height / 2
        xScale: area.pressed ? 1.05 : 1
        yScale: area.pressed ? 0.9 : 1
        Behavior on xScale { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.28 : 1; epsilon: 0.002 } }
        Behavior on yScale { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.28 : 1; epsilon: 0.002 } }
    }

    Behavior on color { ColorAnimation { duration: 167; easing.type: Easing.OutQuint } }
    Behavior on opacity { NumberAnimation { duration: 167 } }

    // The lit glass of the main button: brighter at the top, as light falls from above.
    Rectangle {
        anchors.fill: parent
        radius: btn.radius
        visible: btn.primary
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.22) }
            GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.02) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.08) }
        }
    }

    ChoutesSheen {
        radius: btn.radius
        hovered: area.containsMouse && btn.active
        pointerX: area.mouseX
        pointerY: area.mouseY
        rim: true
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
