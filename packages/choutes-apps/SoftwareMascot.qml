/*
    Picture of an empty or waiting state. Since design 3 (5.6.0) the ChoutesOS applications use
    no mascot: each scene is shown as one calm line icon on a round tinted surface.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: mascot
    property string scene: "hello"
    property int size: 160
    property bool badge: true
    width: Math.round(size * 0.5)
    height: width

    readonly property var glyphs: ({
        "hello": "sparkles", "presents": "sparkles", "repair": "settings", "gamer": "gamepad",
        "reader": "info", "sleepy": "clock", "party": "check", "delivery": "package",
        "explorer": "search", "coder": "code", "oops": "alert", "guard": "shield", "guide": "help"
    })

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: theme.c.accentSoft
        border.width: 1
        border.color: theme.c.accentSoftBorder
    }
    ChoutesGlyph {
        anchors.centerIn: parent
        name: mascot.glyphs[mascot.scene] || "sparkles"
        size: Math.round(parent.width * 0.44)
        lineWidth: 1.8
        color: theme.c.accentText
    }
}
