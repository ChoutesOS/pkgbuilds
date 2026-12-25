/*
    Line icons of the ChoutesOS login screen, drawn as vector paths on a 24 x 24 grid.
    Some shapes follow Lucide icons (ISC License, Copyright (c) Lucide Contributors). The eye that
    shows the password (an almond eye) and the closed eye that hides it are ChoutesOS's own.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Shapes

Item {
    id: glyph
    property string name: "dot"
    property color color: "#FFFFFF"
    property real size: 24
    property real lineWidth: 2

    width: size
    height: size

    readonly property var paths: ({
        "dot": "M 12 12 L 12.01 12",
        "power": "M 12 2 L 12 12 M 18.36 6.64 A 9 9 0 1 1 5.64 6.64",
        "restart": "M 21 12 A 9 9 0 1 1 12 3 C 14.52 3 16.93 4 18.74 5.74 L 21 8 M 21 3 L 21 8 L 16 8",
        "moon": "M 12 3 A 6 6 0 0 0 21 12 A 9 9 0 1 1 12 3 Z",
        "arrowRight": "M 5 12 L 19 12 M 12 5 L 19 12 L 12 19",
        "chevronDown": "M 6 9 L 12 15 L 18 9",
        "alert": "M 10.29 3.86 L 1.82 18 A 2 2 0 0 0 3.53 21 L 20.47 21 A 2 2 0 0 0 22.18 18 L 13.71 3.86 A 2 2 0 0 0 10.29 3.86 Z M 12 9 L 12 13 M 12 17 L 12.01 17",
        "monitor": "M 4 3 L 20 3 A 2 2 0 0 1 22 5 L 22 15 A 2 2 0 0 1 20 17 L 4 17 A 2 2 0 0 1 2 15 L 2 5 A 2 2 0 0 1 4 3 Z M 8 21 L 16 21 M 12 17 L 12 21",
        "keyboard": "M 4 5 L 20 5 A 2 2 0 0 1 22 7 L 22 17 A 2 2 0 0 1 20 19 L 4 19 A 2 2 0 0 1 2 17 L 2 7 A 2 2 0 0 1 4 5 Z M 6 9 L 6.01 9 M 10 9 L 10.01 9 M 14 9 L 14.01 9 M 18 9 L 18.01 9 M 6 13 L 6.01 13 M 18 13 L 18.01 13 M 10 13 L 14 13 M 7 16 L 17 16",
        "eye": "M 2.5 12 Q 12 2.5 21.5 12 Q 12 21.5 2.5 12 Z M 12 8.5 A 3.5 3.5 0 1 0 12 15.5 A 3.5 3.5 0 1 0 12 8.5 Z M 12 12 L 12.01 12",
        "eyeOff": "M 2.5 9.5 Q 12 19 21.5 9.5 M 5.6 13.4 L 4 16 M 12 15.6 L 12 18.8 M 18.4 13.4 L 20 16",
        "accessibility": "M 12 3.5 A 1.5 1.5 0 1 0 12 6.5 A 1.5 1.5 0 1 0 12 3.5 Z M 5 8.5 L 12 10 L 19 8.5 M 12 10 L 12 14.5 M 8.5 20.5 L 12 14.5 L 15.5 20.5",
        "wifi": "M 12 20 L 12.01 20 M 2 8.82 A 15 15 0 0 1 22 8.82 M 5 12.86 A 10 10 0 0 1 19 12.86 M 8.5 16.43 A 5 5 0 0 1 15.5 16.43",
        "wifiOff": "M 12 20 L 12.01 20 M 8.5 16.43 A 5 5 0 0 1 15.5 16.43 M 5 12.86 A 10 10 0 0 1 9.5 10.6 M 2 8.82 A 15 15 0 0 1 6 6.4 M 10.66 5.06 A 15 15 0 0 1 22 8.82 M 16.85 11.25 A 10 10 0 0 1 19 12.86 M 2 2 L 22 22",
        "network": "M 9 2 L 15 2 L 15 8 L 9 8 Z M 16 16 L 22 16 L 22 22 L 16 22 Z M 2 16 L 8 16 L 8 22 L 2 22 Z M 5 16 L 5 12 L 19 12 L 19 16 M 12 12 L 12 8",
        "user": "M 20 21 L 20 19 A 4 4 0 0 0 16 15 L 8 15 A 4 4 0 0 0 4 19 L 4 21 M 12 3 A 4 4 0 1 0 12 11 A 4 4 0 1 0 12 3 Z",
        "check": "M 20 6 L 9 17 L 4 12",
        "refresh": "M 3 12 A 9 9 0 0 1 18.36 5.64 L 21 8 M 21 3 L 21 8 L 16 8 M 21 12 A 9 9 0 0 1 5.64 18.36 L 3 16 M 8 16 L 3 16 L 3 21",
        "cpu": "M 6 4 L 18 4 A 2 2 0 0 1 20 6 L 20 18 A 2 2 0 0 1 18 20 L 6 20 A 2 2 0 0 1 4 18 L 4 6 A 2 2 0 0 1 6 4 Z M 9 9 L 15 9 L 15 15 L 9 15 Z M 9 1 L 9 4 M 15 1 L 15 4 M 9 20 L 9 23 M 15 20 L 15 23 M 20 9 L 23 9 M 20 14 L 23 14 M 1 9 L 4 9 M 1 14 L 4 14",
        "package": "M 21 8 L 12 3 L 3 8 L 3 16 L 12 21 L 21 16 Z M 3 8 L 12 13 L 21 8 M 12 13 L 12 21 M 7.5 5.5 L 16.5 10.5",
        "clock": "M 12 2 A 10 10 0 1 0 12 22 A 10 10 0 1 0 12 2 Z M 12 6 L 12 12 L 16 14",
        "shield": "M 12 22 C 12 22 20 18 20 12 L 20 5 L 12 2 L 4 5 L 4 12 C 4 18 12 22 12 22 Z M 9 12 L 11 14 L 15 10",
        "play": "M 7 4 L 19 12 L 7 20 Z",
        "pause": "M 7 4 L 10 4 L 10 20 L 7 20 Z M 14 4 L 17 4 L 17 20 L 14 20 Z",
        "previous": "M 18 19 L 9 12 L 18 5 Z M 6 5 L 6 19",
        "next": "M 6 5 L 15 12 L 6 19 Z M 18 5 L 18 19",
        "bell": "M 6 8 A 6 6 0 0 1 18 8 C 18 15 21 17 21 17 L 3 17 C 3 17 6 15 6 8 M 10.3 21 A 1.94 1.94 0 0 0 13.7 21",
        "music": "M 9 18 L 9 5 L 21 3 L 21 16 M 6 15 A 3 3 0 1 0 6 21 A 3 3 0 1 0 6 15 Z M 18 13 A 3 3 0 1 0 18 19 A 3 3 0 1 0 18 13 Z",
        "sun": "M 12 8 A 4 4 0 1 0 12 16 A 4 4 0 1 0 12 8 Z M 12 2 L 12 4 M 12 20 L 12 22 M 4.93 4.93 L 6.34 6.34 M 17.66 17.66 L 19.07 19.07 M 2 12 L 4 12 M 20 12 L 22 12 M 6.34 17.66 L 4.93 19.07 M 19.07 4.93 L 17.66 6.34",
        "cloud": "M 17.5 19 L 9 19 A 7 7 0 1 1 15.71 10 L 17.5 10 A 4.5 4.5 0 1 1 17.5 19 Z",
        "cloudSun": "M 12 2 L 12 4 M 4.93 4.93 L 6.34 6.34 M 20 12 L 22 12 M 19.07 4.93 L 17.66 6.34 M 15.95 12.65 A 4 4 0 0 0 10.02 8.52 M 13 22 L 7 22 A 5 5 0 1 1 11.9 16 L 13 16 A 3 3 0 0 1 13 22 Z",
        "cloudMoon": "M 13 16 A 3 3 0 1 1 13 22 L 7 22 A 5 5 0 1 1 11.9 16 Z M 10.1 9 A 6 6 0 0 1 16 4 A 4 4 0 0 0 22 10 A 6 6 0 0 1 19 15.2",
        "rain": "M 4 14.9 A 7 7 0 1 1 15.71 8 L 17.5 8 A 4.5 4.5 0 0 1 20 16.24 M 16 14 L 16 20 M 8 14 L 8 20 M 12 16 L 12 22",
        "snow": "M 4 14.9 A 7 7 0 1 1 15.71 8 L 17.5 8 A 4.5 4.5 0 0 1 20 16.24 M 8 15 L 8.01 15 M 8 19 L 8.01 19 M 12 17 L 12.01 17 M 12 21 L 12.01 21 M 16 15 L 16.01 15 M 16 19 L 16.01 19",
        "storm": "M 6 16.33 A 7 7 0 1 1 15.71 8 L 17.5 8 A 4.5 4.5 0 0 1 18 16.97 M 13 12 L 10 17 L 14 17 L 11 22",
        "fog": "M 4 14.9 A 7 7 0 1 1 15.71 8 L 17.5 8 A 4.5 4.5 0 0 1 20 16.24 M 16 17 L 7 17 M 17 21 L 9 21"
    })

    Shape {
        width: 24
        height: 24
        scale: glyph.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: glyph.color
            strokeWidth: glyph.lineWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: glyph.paths[glyph.name] !== undefined ? glyph.paths[glyph.name] : glyph.paths["dot"] }
        }
    }
}
