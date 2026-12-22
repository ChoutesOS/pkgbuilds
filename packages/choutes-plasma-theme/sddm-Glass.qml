/*
    ChoutesOS glass (login and lock screens), in the style of rust-glass: the blurred background
    behind the card, a tint, a rim of light along the edge (brightest at the top) and a soft
    shadow. Without GPU effects (software rendering) it is a plain translucent card.
    frost is a full-screen blurred copy of the background; place() lines it up with the card.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Effects

Item {
    id: glass
    property Item frost: null
    property real radius: 16
    property real unit: 1
    property bool light: false
    property bool hovered: false
    property bool raised: true           // shadow under the card
    property color tint: light ? "#73FFFFFF" : "#8C141120"
    property color flat: light ? "#B3FFFFFF" : "#C0110E1F"   // without effects
    property color line: light ? "#261E1B2A" : "#24FFFFFF"
    property color glow: "transparent"   // a coloured rim, for example red after a wrong password
    readonly property bool effects: GraphicsInfo.api !== GraphicsInfo.Software && frost !== null

    property rect area: Qt.rect(0, 0, 1, 1)
    function place() {
        if (!glass.frost || glass.width <= 0 || glass.height <= 0)
            return;
        var r = glass.mapToItem(glass.frost, 0, 0, glass.width, glass.height);
        if (r.x !== area.x || r.y !== area.y || r.width !== area.width || r.height !== area.height)
            glass.area = r;
    }
    onWidthChanged: place()
    onHeightChanged: place()
    Component.onCompleted: place()

    property real rim: hovered ? 1 : 0
    Behavior on rim { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    RectangularShadow {
        anchors.fill: parent
        visible: glass.effects && glass.raised
        radius: glass.radius
        offset.y: Math.round(12 * glass.unit)
        blur: Math.round(36 * glass.unit)
        spread: -Math.round(6 * glass.unit)
        color: glass.light ? "#2E3A2470" : "#80000000"
    }

    ShaderEffectSource {
        id: behind
        visible: false
        sourceItem: glass.effects ? glass.frost : null
        sourceRect: glass.area
        live: true
    }
    Rectangle {
        id: shape
        anchors.fill: parent
        radius: glass.radius
        visible: false
        layer.enabled: glass.effects
    }
    MultiEffect {
        anchors.fill: parent
        visible: glass.effects
        source: behind
        maskEnabled: true
        maskSource: shape
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        saturation: 0.25
        brightness: glass.light ? 0.06 : -0.04
    }

    // Tint (or the plain card without effects).
    Rectangle {
        anchors.fill: parent
        radius: glass.radius
        color: glass.effects ? glass.tint : glass.flat
        Behavior on color { ColorAnimation { duration: 250 } }
    }

    // Rim of light: a thin edge, bright at the top and fading towards the bottom.
    Rectangle {
        id: rimFill
        anchors.fill: parent
        radius: glass.radius
        visible: false
        layer.enabled: glass.effects
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, (glass.light ? 0.95 : 0.34) + 0.2 * glass.rim) }
            GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, (glass.light ? 0.55 : 0.12) + 0.1 * glass.rim) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, (glass.light ? 0.35 : 0.06) + 0.08 * glass.rim) }
        }
    }
    Rectangle {
        id: ring
        anchors.fill: parent
        radius: glass.radius
        color: "transparent"
        border.width: Math.max(1, Math.round(1.2 * glass.unit))
        border.color: "#FFFFFFFF"
        visible: false
        layer.enabled: glass.effects
    }
    MultiEffect {
        anchors.fill: parent
        visible: glass.effects
        source: rimFill
        maskEnabled: true
        maskSource: ring
        maskThresholdMin: 0.3
        maskSpreadAtMin: 0.4
    }
    // Inner light at the top edge, as on rust-glass.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        height: Math.min(parent.height / 2, Math.round(60 * glass.unit))
        radius: glass.radius
        visible: glass.effects
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, glass.light ? 0.30 : 0.07) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0) }
        }
    }
    // Without effects, or with a coloured rim: a plain edge.
    Rectangle {
        anchors.fill: parent
        radius: glass.radius
        color: "transparent"
        border.width: glass.glow.a > 0 ? Math.max(1, Math.round(1.5 * glass.unit)) : 1
        border.color: glass.glow.a > 0 ? glass.glow : glass.line
        visible: !glass.effects || glass.glow.a > 0
        Behavior on border.color { ColorAnimation { duration: 200 } }
    }
}
