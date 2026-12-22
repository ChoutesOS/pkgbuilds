/*
    ChoutesOS glass card (login and lock screens): Glass behind its content, and the entrance of
    rust-glass: the card rises with a spring, grows to its size and its content comes into
    focus. Cards with a higher order come in a little later. The rim lights up under the mouse.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Effects

Item {
    id: card
    property var theme: null
    property Item frost: null
    property int order: 0
    property bool entering: true          // false: no entrance (the card is shown at once)
    property color glow: "transparent"
    readonly property real unit: theme ? theme.u : 1
    property real radius: Math.round(20 * unit)
    property real padding: Math.round(18 * unit)
    default property alias content: inner.data
    readonly property alias contentWidth: inner.width

    implicitHeight: inner.height + 2 * padding

    property real focusBlur: entering ? 1 : 0
    opacity: entering ? 0 : 1
    transform: [
        Translate { id: lift; y: card.entering ? Math.round(24 * card.unit) : 0 },
        Scale {
            id: grow
            origin.x: card.width / 2
            origin.y: card.height / 2
            xScale: card.entering ? 0.96 : 1
            yScale: xScale
        }
    ]

    SequentialAnimation {
        id: entrance
        running: card.entering
        PauseAnimation { duration: 140 + card.order * 90 }
        ParallelAnimation {
            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 360; easing.type: Easing.OutCubic }
            NumberAnimation { target: lift; property: "y"; to: 0; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
            NumberAnimation { target: grow; property: "xScale"; to: 1; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
            NumberAnimation { target: card; property: "focusBlur"; to: 0; duration: 560; easing.type: Easing.OutCubic }
        }
        ScriptAction { script: glass.place() }
    }
    // Keeps the blurred background behind the card while it moves (often while it enters).
    Timer {
        interval: entrance.running ? 30 : 800
        repeat: true
        running: card.visible
        onTriggered: glass.place()
    }

    HoverHandler { id: hover }

    Glass {
        id: glass
        anchors.fill: parent
        frost: card.frost
        radius: card.radius
        unit: card.unit
        light: card.theme ? card.theme.light : false
        line: card.theme ? card.theme.line : "#24FFFFFF"
        hovered: hover.hovered
        glow: card.glow
    }

    Item {
        id: inner
        x: card.padding
        y: card.padding
        width: card.width - 2 * card.padding
        height: childrenRect.height
        layer.enabled: glass.effects && card.focusBlur > 0.01
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: card.focusBlur
            blurMax: 24
        }
    }
}
