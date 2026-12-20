/*
    Line icons of the ChoutesOS login screen, drawn as vector paths on a 24 x 24 grid.
    Some shapes follow Lucide icons (ISC License, Copyright (c) Lucide Contributors).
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
        "eye": "M 2 12 C 4.5 7 8 5 12 5 C 16 5 19.5 7 22 12 C 19.5 17 16 19 12 19 C 8 19 4.5 17 2 12 Z M 12 9 A 3 3 0 1 0 12 15 A 3 3 0 1 0 12 9 Z",
        "eyeOff": "M 2 12 C 4.5 7 8 5 12 5 C 16 5 19.5 7 22 12 C 19.5 17 16 19 12 19 C 8 19 4.5 17 2 12 Z M 12 9 A 3 3 0 1 0 12 15 A 3 3 0 1 0 12 9 Z M 3 3 L 21 21",
        "accessibility": "M 16 3 A 1 1 0 1 0 16 5 A 1 1 0 1 0 16 3 Z M 18 19 L 19 12 L 13 13 M 5 8 L 8 5 L 13.5 8 L 11.14 11.5 M 4.24 14.5 A 5 5 0 0 0 11.12 20.5 M 13.76 17.5 A 5 5 0 0 0 6.88 11.5",
        "wifi": "M 12 20 L 12.01 20 M 2 8.82 A 15 15 0 0 1 22 8.82 M 5 12.86 A 10 10 0 0 1 19 12.86 M 8.5 16.43 A 5 5 0 0 1 15.5 16.43",
        "wifiOff": "M 12 20 L 12.01 20 M 8.5 16.43 A 5 5 0 0 1 15.5 16.43 M 5 12.86 A 10 10 0 0 1 9.5 10.6 M 2 8.82 A 15 15 0 0 1 6 6.4 M 10.66 5.06 A 15 15 0 0 1 22 8.82 M 16.85 11.25 A 10 10 0 0 1 19 12.86 M 2 2 L 22 22",
        "network": "M 9 2 L 15 2 L 15 8 L 9 8 Z M 16 16 L 22 16 L 22 22 L 16 22 Z M 2 16 L 8 16 L 8 22 L 2 22 Z M 5 16 L 5 12 L 19 12 L 19 16 M 12 12 L 12 8",
        "user": "M 20 21 L 20 19 A 4 4 0 0 0 16 15 L 8 15 A 4 4 0 0 0 4 19 L 4 21 M 12 3 A 4 4 0 1 0 12 11 A 4 4 0 1 0 12 3 Z"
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
