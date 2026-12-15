/*
    ChoutesOS login splash, shown while Plasma starts, the same as the boot splash: the
    horizontal ChoutesOS logo with a soft purple light that breathes, a gentle sheen of light
    that glides across the logo every few seconds, and a thin rounded progress bar that fills
    with each step of the start, with a glowing end and a faint shine running along it.
    Nothing turns. ChoutesOS Light uses the light variant. Sizes follow the screen size, so
    it looks the same on every resolution.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: root
    // ChoutesOS Light: true (set when the package is built)
    readonly property bool light: false

    // Set by ksplashqml: 1 to 6 while the session starts.
    property int stage

    color: light ? "#f5f4f9" : "#0b0a12"

    readonly property int logoWidth: Math.min(Math.round(width * 0.34), Math.round(height * 0.62), Math.round(width * 0.8))
    readonly property int frames: 28
    property int sheenFrame: -1

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        // The light behind the logo breathes slowly.
        Image {
            id: glow
            anchors.centerIn: logo
            width: Math.round(root.logoWidth * 1.5)
            height: width
            source: root.light ? "images/glow-light.png" : "images/glow-dark.png"
            sourceSize.width: 512
            sourceSize.height: 512
            smooth: true
            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { from: 0.75; to: 1; duration: 1800; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1; to: 0.75; duration: 1800; easing.type: Easing.InOutSine }
            }
        }

        Image {
            id: logo
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(root.height * 0.45 - height / 2)
            width: root.logoWidth
            height: Math.round(width * 261 / 1024)
            source: root.light ? "images/logo-light.png" : "images/logo.png"
            sourceSize.width: 1024
            smooth: true
            mipmap: true
        }

        // The sheen: pictures of a light moving across the logo, laid over it.
        Image {
            anchors.fill: logo
            visible: root.sheenFrame >= 0
            source: root.sheenFrame < 0 ? ""
                    : (root.light ? "images/sheen-light-" : "images/sheen-dark-")
                      + (root.sheenFrame < 10 ? "0" : "") + root.sheenFrame + ".png"
            sourceSize.width: 1024
            smooth: true
            mipmap: true
        }

        // Progress: a faint track, a purple fill with a shine, and a glowing end.
        Rectangle {
            id: track
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: Math.round(root.height * 0.075)
            width: Math.round(root.logoWidth * 0.45)
            height: Math.max(3, Math.round(root.height * 4 / 1080))
            radius: height / 2
            color: root.light ? "#1f1e1b2a" : "#24ffffff"

            Rectangle {
                id: fill
                height: parent.height
                radius: parent.radius
                clip: true
                width: Math.max(height, parent.width * Math.min(1, Math.max(0, root.stage) / 6))
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#7c46f3" }
                    GradientStop { position: 1.0; color: "#c4aaff" }
                }
                Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }

                Rectangle {
                    id: shine
                    width: Math.round(track.width * 0.3)
                    height: parent.height
                    opacity: 0.7
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#00ffffff" }
                        GradientStop { position: 0.5; color: "#99ffffff" }
                        GradientStop { position: 1.0; color: "#00ffffff" }
                    }
                    NumberAnimation on x {
                        from: -shine.width
                        to: track.width
                        duration: 2400
                        loops: Animation.Infinite
                    }
                }
            }

            Image {
                id: head
                width: Math.round(track.height * 7)
                height: width
                x: fill.width - width / 2
                y: track.height / 2 - height / 2
                source: root.light ? "images/head-light.png" : "images/head-dark.png"
                sourceSize.width: 96
                sourceSize.height: 96
                smooth: true
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.85; to: 1; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1; to: 0.85; duration: 600; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // Every 4.4 seconds the sheen glides across the logo in about a second.
    SequentialAnimation {
        running: true
        loops: Animation.Infinite
        PauseAnimation { duration: 800 }
        NumberAnimation { target: root; property: "sheenFrame"; from: 0; to: root.frames - 1; duration: 1100 }
        PropertyAction { target: root; property: "sheenFrame"; value: -1 }
        PauseAnimation { duration: 2500 }
    }

    OpacityAnimator {
        target: content
        from: 0
        to: 1
        duration: 400
        easing.type: Easing.OutQuad
        running: true
    }
}
