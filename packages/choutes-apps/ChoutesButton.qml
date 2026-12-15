/*
    Button of the ChoutesOS applications. Follows the light or dark colours of the system
    (context property "theme"). Primary buttons use the ChoutesOS purple. "glyph" names a
    ChoutesOS line icon (ChoutesGlyph.qml).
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
    // Pack 267: a progress ring instead of the line icon while its work runs (Software).
    property bool ring: false
    property real ringValue: -1
    signal activated()

    implicitWidth: Math.max(compact ? 64 : 88, row.implicitWidth + (compact ? 24 : 32))
    implicitHeight: compact ? 34 : 40
    width: implicitWidth
    height: implicitHeight
    radius: compact ? 10 : 12
    opacity: active || ring ? 1 : 0.45
    scale: area.pressed ? 0.97 : 1
    color: btn.primary
           ? (area.pressed ? theme.c.accentPressed : area.containsMouse ? theme.c.accentHover : theme.c.accent)
           : (area.pressed ? theme.c.btnPressed : area.containsMouse ? theme.c.btnHover : theme.c.btnBg)
    border.width: btn.primary ? 0 : 1
    border.color: area.containsMouse && btn.active ? theme.c.borderStrong : theme.c.btnBorder

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }
    Behavior on opacity { NumberAnimation { duration: 160 } }

    // Primary: the purple of the logo, from light to deep, as in the installer.
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        visible: btn.primary
        opacity: area.pressed ? 0.85 : 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: area.containsMouse && btn.active ? theme.c.accentHover : theme.c.accent }
            GradientStop { position: 1.0; color: theme.c.accentDeep }
        }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        ChoutesRing {
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.ring
            width: btn.compact ? 16 : 18
            height: width
            lineWidth: 2.4
            value: btn.ringValue
            color: btn.primary ? theme.c.onAccent : theme.c.accent
            trackColor: btn.primary ? Qt.rgba(1, 1, 1, 0.3) : theme.c.track
        }
        ChoutesGlyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.glyph !== "" && !btn.ring
            name: btn.glyph
            size: btn.compact ? 14 : 16
            lineWidth: 2.2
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
