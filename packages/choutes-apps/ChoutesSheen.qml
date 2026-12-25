/*
    The light of the rust-glass toolkit (github.com/MasterKPG/rust-glass), as on choutes.com:
    a soft light that follows the pointer across a button or card, and a thin rim of light on
    its edge. Put it inside a rounded item, below its MouseArea, and give it that area's pointer.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Shapes

Item {
    id: sheen
    property real radius: 8
    property bool hovered: false
    property real pointerX: width / 2
    property real pointerY: height / 2
    property bool rim: true
    anchors.fill: parent
    // the light goes with rust-glass when it is turned off in Settings
    visible: theme.glass

    // The light follows the pointer with the spring of rust-glass (SMOOTH: 0.38 s, damping 0.86).
    property real lx: pointerX
    property real ly: pointerY
    Behavior on lx { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.55 : 1; epsilon: 0.5 } }
    Behavior on ly { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.55 : 1; epsilon: 0.5 } }

    Shape {
        anchors.fill: parent
        opacity: sheen.hovered ? 1 : 0
        visible: opacity > 0
        preferredRendererType: Shape.CurveRenderer
        Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }
        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: sheen.lx; centerY: sheen.ly
                focalX: sheen.lx; focalY: sheen.ly
                centerRadius: Math.max(120, Math.min(sheen.width, 260) * 0.75)
                focalRadius: 0
                GradientStop { position: 0; color: theme.c.sheen }
                GradientStop { position: 1; color: "transparent" }
            }
            PathRectangle {
                x: 0; y: 0
                width: sheen.width; height: sheen.height
                radius: sheen.radius
            }
        }
    }
    // Rim light of the glass: the light falls from above, so the upper edge shines.
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: sheen.radius + 1
        visible: sheen.rim
        clip: true
        Rectangle {
            width: sheen.width
            height: sheen.height
            radius: sheen.radius
            color: "transparent"
            border.width: 1
            border.color: theme.c.rim
        }
    }
}
