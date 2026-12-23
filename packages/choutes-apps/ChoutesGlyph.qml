/*
    Line icons of the ChoutesOS applications, drawn as vector paths on a 24 x 24 grid, so they
    look the same with every icon theme and take the colour of the light or dark theme.
    Some shapes follow Lucide icons (ISC License, Copyright (c) Lucide Contributors).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Shapes

Item {
    id: glyph
    property string name: "dot"
    property color color: theme.c.text
    property real size: 24
    property real lineWidth: 2

    width: size
    height: size
    // The software renderer of Qt Quick (computers without 3D graphics) draws a Shape even outside
    // the clip of a scrolling page; drawn as a layer, the icon is clipped like any other item.
    layer.enabled: GraphicsInfo.api === GraphicsInfo.Software
    layer.smooth: true

    // An unknown name is a mistake in a ChoutesOS window; the package check fails on it.
    function check() {
        if (name !== "" && paths[name] === undefined)
            console.warn("ChoutesGlyph: unknown line icon " + name);
    }
    onNameChanged: check()
    Component.onCompleted: check()

    readonly property var paths: ({
        "dot": "M 12 12 L 12.01 12",
        "check": "M 5 12.5 L 9.5 17 L 19 7",
        "close": "M 6 6 L 18 18 M 18 6 L 6 18",
        "refresh": "M 21 12 A 9 9 0 1 1 12 3 C 14.52 3 16.93 4 18.74 5.74 L 21 8 M 21 3 L 21 8 L 16 8",
        "alert": "M 10.29 3.86 L 1.82 18 A 2 2 0 0 0 3.53 21 L 20.47 21 A 2 2 0 0 0 22.18 18 L 13.71 3.86 A 2 2 0 0 0 10.29 3.86 Z M 12 9 L 12 13 M 12 17 L 12.01 17",
        "download": "M 12 3 L 12 15 M 7 10 L 12 15 L 17 10 M 21 15 L 21 19 A 2 2 0 0 1 19 21 L 5 21 A 2 2 0 0 1 3 19 L 3 15",
        "cpu": "M 6 4 L 18 4 A 2 2 0 0 1 20 6 L 20 18 A 2 2 0 0 1 18 20 L 6 20 A 2 2 0 0 1 4 18 L 4 6 A 2 2 0 0 1 6 4 Z M 9 9 L 15 9 L 15 15 L 9 15 Z M 9 1 L 9 4 M 15 1 L 15 4 M 9 20 L 9 23 M 15 20 L 15 23 M 20 9 L 23 9 M 20 14 L 23 14 M 1 9 L 4 9 M 1 14 L 4 14",
        "gpu": "M 2 5 L 2 20 M 2 7 L 21 7 A 1 1 0 0 1 22 8 L 22 16 A 1 1 0 0 1 21 17 L 2 17 M 6 17 L 6 20 M 10 17 L 10 20 M 12 12 A 3 3 0 1 0 18 12 A 3 3 0 1 0 12 12 Z M 6 10.5 L 8 10.5 M 6 13.5 L 8 13.5",
        "monitor": "M 4 3 L 20 3 A 2 2 0 0 1 22 5 L 22 15 A 2 2 0 0 1 20 17 L 4 17 A 2 2 0 0 1 2 15 L 2 5 A 2 2 0 0 1 4 3 Z M 8 21 L 16 21 M 12 17 L 12 21",
        "wifi": "M 2 8.82 A 15 15 0 0 1 22 8.82 M 5 12.86 A 10 10 0 0 1 19 12.86 M 8.5 16.43 A 5 5 0 0 1 15.5 16.43 M 12 20 L 12.01 20",
        "network": "M 9 2 L 15 2 L 15 8 L 9 8 Z M 3 16 L 9 16 L 9 22 L 3 22 Z M 15 16 L 21 16 L 21 22 L 15 22 Z M 12 8 L 12 12 M 6 16 L 6 12 L 18 12 L 18 16",
        "audio": "M 11 5 L 6 9 L 2 9 L 2 15 L 6 15 L 11 19 Z M 15.54 8.46 A 5 5 0 0 1 15.54 15.54 M 19.07 4.93 A 10 10 0 0 1 19.07 19.07",
        "printer": "M 6 9 L 6 2 L 18 2 L 18 9 M 6 18 L 4 18 A 2 2 0 0 1 2 16 L 2 11 A 2 2 0 0 1 4 9 L 20 9 A 2 2 0 0 1 22 11 L 22 16 A 2 2 0 0 1 20 18 L 18 18 M 6 14 L 18 14 L 18 22 L 6 22 Z",
        "firmware": "M 5 4 L 19 4 A 1 1 0 0 1 20 5 L 20 19 A 1 1 0 0 1 19 20 L 5 20 A 1 1 0 0 1 4 19 L 4 5 A 1 1 0 0 1 5 4 Z M 13 7 L 9 12.5 L 12 12.5 L 11 17 L 15 11.5 L 12 11.5 Z",
        "kernel": "M 12 2 L 3 7 L 12 12 L 21 7 Z M 3 17 L 12 22 L 21 17 M 3 12 L 12 17 L 21 12",
        "shield": "M 12 22 C 12 22 20 18 20 12 L 20 5 L 12 2 L 4 5 L 4 12 C 4 18 12 22 12 22 Z M 9 12 L 11 14 L 15 10",
        "heart": "M 19 14 C 20.49 12.54 22 10.79 22 8.5 A 5.5 5.5 0 0 0 16.5 3 C 14.74 3 13.5 3.5 12 5 C 10.5 3.5 9.26 3 7.5 3 A 5.5 5.5 0 0 0 2 8.5 C 2 10.8 3.5 12.55 5 14 L 12 21 Z",
        "globe": "M 12 2 A 10 10 0 1 0 12 22 A 10 10 0 1 0 12 2 Z M 2 12 L 22 12 M 12 2 C 9.5 4.7 8 8.3 8 12 C 8 15.7 9.5 19.3 12 22 M 12 2 C 14.5 4.7 16 8.3 16 12 C 16 15.7 14.5 19.3 12 22",
        "users": "M 16 21 L 16 19 A 4 4 0 0 0 12 15 L 6 15 A 4 4 0 0 0 2 19 L 2 21 M 9 3 A 4 4 0 1 0 9 11 A 4 4 0 1 0 9 3 Z M 22 21 L 22 19 A 4 4 0 0 0 19 15.13 M 16 3.13 A 4 4 0 0 1 16 10.88",
        "code": "M 16 18 L 22 12 L 16 6 M 8 6 L 2 12 L 8 18",
        "power": "M 12 2 L 12 12 M 18.36 6.64 A 9 9 0 1 1 5.64 6.64",
        "package": "M 21 8 L 12 3 L 3 8 L 3 16 L 12 21 L 21 16 Z M 3 8 L 12 13 L 21 8 M 12 13 L 12 21 M 7.5 5.5 L 16.5 10.5",
        "pencil": "M 4 20 L 4 16 L 15.5 4.5 A 2.12 2.12 0 0 1 18.5 4.5 L 19.5 5.5 A 2.12 2.12 0 0 1 19.5 8.5 L 8 20 Z M 13.5 6.5 L 17.5 10.5",
        "sparkles": "M 12 3 L 13.9 8.1 L 19 10 L 13.9 11.9 L 12 17 L 10.1 11.9 L 5 10 L 10.1 8.1 Z M 19 15 L 19.8 17.2 L 22 18 L 19.8 18.8 L 19 21 L 18.2 18.8 L 16 18 L 18.2 17.2 Z",
        "mouse": "M 12 2 A 7 7 0 0 0 5 9 L 5 15 A 7 7 0 0 0 19 15 L 19 9 A 7 7 0 0 0 12 2 Z M 12 6 L 12 10",
        "tablet": "M 6 2 L 18 2 A 2 2 0 0 1 20 4 L 20 20 A 2 2 0 0 1 18 22 L 6 22 A 2 2 0 0 1 4 20 L 4 4 A 2 2 0 0 1 6 2 Z M 12 18 L 12.01 18",
        "fingerprint": "M 12 10 A 2 2 0 0 0 10 12 C 10 14 10 16.5 9 19 M 14 13.12 C 14 15.5 14 18 13 21 M 17.29 21 C 17.41 20.4 17.71 18.7 17.78 18 M 2 12 A 10 10 0 0 1 20 6 M 2 16 L 2.01 16 M 21.8 16 C 22 14 21.93 10.65 21.8 10 M 5 19.5 C 5.5 18 6 15 6 12 A 6 6 0 0 1 6.34 10 M 8.65 22 C 8.86 21.34 9.08 20.68 9.2 20 M 9 6.8 A 6 6 0 0 1 18 12 L 18 14",
        "camera": "M 16 10.5 L 21.25 7.44 A 0.5 0.5 0 0 1 22 7.87 L 22 16.07 A 0.5 0.5 0 0 1 21.22 16.48 L 16 13 M 4 6 L 14 6 A 2 2 0 0 1 16 8 L 16 16 A 2 2 0 0 1 14 18 L 4 18 A 2 2 0 0 1 2 16 L 2 8 A 2 2 0 0 1 4 6 Z",
        "gamepad": "M 6 11 L 10 11 M 8 9 L 8 13 M 15 12 L 15.01 12 M 18 10 L 18.01 10 M 17.32 5 L 6.68 5 A 4 4 0 0 0 2.7 8.59 C 2.68 8.74 2.67 8.88 2.65 9.02 C 2.49 10.27 2 14.39 2 15.5 A 3 3 0 0 0 5 18.5 C 6 18.5 6.5 18 7 17.5 L 8.41 16.09 A 2 2 0 0 1 9.83 15.5 L 14.17 15.5 A 2 2 0 0 1 15.59 16.09 L 17 17.5 C 17.5 18 18 18.5 19 18.5 A 3 3 0 0 0 22 15.5 C 22 14.39 21.51 10.27 21.35 9.02 C 21.33 8.88 21.32 8.74 21.3 8.59 A 4 4 0 0 0 17.32 5 Z",
        "info": "M 12 2 A 10 10 0 1 0 12 22 A 10 10 0 1 0 12 2 Z M 12 16 L 12 12 M 12 8 L 12.01 8",
        "help": "M 12 2 A 10 10 0 1 0 12 22 A 10 10 0 1 0 12 2 Z M 9.09 9 A 3 3 0 0 1 14.92 10 C 14.92 12 11.92 13 11.92 13 M 12 17 L 12.01 17",
        "chevronDown": "M 6 9 L 12 15 L 18 9",
        "chevronRight": "M 9 6 L 15 12 L 9 18",
        "arrowRight": "M 5 12 L 19 12 M 12 5 L 19 12 L 12 19",
        "arrowLeft": "M 19 12 L 5 12 M 12 19 L 5 12 L 12 5",
        "library": "M 4 4 L 8 4 L 8 20 L 4 20 Z M 10 4 L 14 4 L 14 20 L 10 20 Z M 15.5 5.2 L 19.4 4.3 L 22.6 19.9 L 18.7 20.8 Z",
        "clock": "M 12 2 A 10 10 0 1 0 12 22 A 10 10 0 1 0 12 2 Z M 12 6 L 12 12 L 16 14",
        "bolt": "M 13 2 L 3 14 L 12 14 L 11 22 L 21 10 L 12 10 Z",
        "search": "M 11 3 A 8 8 0 1 0 11 19 A 8 8 0 1 0 11 3 Z M 21 21 L 16.65 16.65",
        "apps": "M 4 3 L 9 3 A 1 1 0 0 1 10 4 L 10 9 A 1 1 0 0 1 9 10 L 4 10 A 1 1 0 0 1 3 9 L 3 4 A 1 1 0 0 1 4 3 Z M 15 3 L 20 3 A 1 1 0 0 1 21 4 L 21 9 A 1 1 0 0 1 20 10 L 15 10 A 1 1 0 0 1 14 9 L 14 4 A 1 1 0 0 1 15 3 Z M 15 14 L 20 14 A 1 1 0 0 1 21 15 L 21 20 A 1 1 0 0 1 20 21 L 15 21 A 1 1 0 0 1 14 20 L 14 15 A 1 1 0 0 1 15 14 Z M 4 14 L 9 14 A 1 1 0 0 1 10 15 L 10 20 A 1 1 0 0 1 9 21 L 4 21 A 1 1 0 0 1 3 20 L 3 15 A 1 1 0 0 1 4 14 Z",
        "store": "M 6 2 L 3 6 L 3 20 A 2 2 0 0 0 5 22 L 19 22 A 2 2 0 0 0 21 20 L 21 6 L 18 2 Z M 3 6 L 21 6 M 16 10 A 4 4 0 0 1 8 10",
        "home": "M 3 10 L 12 3 L 21 10 L 21 20 A 1 1 0 0 1 20 21 L 15 21 L 15 15 L 9 15 L 9 21 L 4 21 A 1 1 0 0 1 3 20 Z",
        "settings": "M 4 21 L 4 14 M 4 10 L 4 3 M 12 21 L 12 12 M 12 8 L 12 3 M 20 21 L 20 16 M 20 12 L 20 3 M 1 14 L 7 14 M 9 8 L 15 8 M 17 16 L 23 16",
        "terminal": "M 4 17 L 10 11 L 4 5 M 12 19 L 20 19",
        "history": "M 3 12 A 9 9 0 1 0 6 5.3 L 3 8 M 3 3 L 3 8 L 8 8 M 12 7 L 12 12 L 16 14",
        "rocket": "M 4.5 16.5 C 3 17.76 2.5 21.5 2.5 21.5 C 2.5 21.5 6.24 21 7.5 19.5 C 8.21 18.66 8.2 17.37 7.41 16.59 A 2.18 2.18 0 0 0 4.5 16.5 Z M 12 15 L 9 12 A 22 22 0 0 1 11 8.05 A 12.88 12.88 0 0 1 22 2 C 22 4.72 21.22 9.5 16 13 A 22.35 22.35 0 0 1 12 15 Z M 9 12 L 4 12 C 4 12 4.55 8.97 6 8 C 7.62 6.92 11 8 11 8 M 12 15 L 12 20 C 12 20 15.03 19.45 16 18 C 17.08 16.38 16 13 16 13",
        "layers": "M 12 2 L 2 7 L 12 12 L 22 7 Z M 2 17 L 12 22 L 22 17 M 2 12 L 12 17 L 22 12",
        "trash": "M 3 6 L 21 6 M 8 6 L 8 4 A 1 1 0 0 1 9 3 L 15 3 A 1 1 0 0 1 16 4 L 16 6 M 5 6 L 6 20 A 1 1 0 0 0 7 21 L 17 21 A 1 1 0 0 0 18 20 L 19 6 M 10 11 L 10 17 M 14 11 L 14 17",
        "image": "M 5 3 L 19 3 A 2 2 0 0 1 21 5 L 21 19 A 2 2 0 0 1 19 21 L 5 21 A 2 2 0 0 1 3 19 L 3 5 A 2 2 0 0 1 5 3 Z M 21 15 L 16 10 L 5 21 M 9 10.5 A 1.5 1.5 0 1 0 9 7.5 A 1.5 1.5 0 1 0 9 10.5",
        "broom": "M 19 3 L 12.5 9.5 M 10 8 L 16 14 L 14 16 L 8 10 Z M 8 10 L 3 15 L 9 21 L 14 16",
        "bluetooth": "M 7 7 L 17 17 L 12 22 L 12 2 L 17 7 L 7 17",
        "scanner": "M 4 13 L 20 13 A 2 2 0 0 1 22 15 L 22 19 A 2 2 0 0 1 20 21 L 4 21 A 2 2 0 0 1 2 19 L 2 15 A 2 2 0 0 1 4 13 Z M 4 13 L 18 4 M 6 17 L 6.01 17 M 10 17 L 18 17",
        "keyboard": "M 4 5 L 20 5 A 2 2 0 0 1 22 7 L 22 17 A 2 2 0 0 1 20 19 L 4 19 A 2 2 0 0 1 2 17 L 2 7 A 2 2 0 0 1 4 5 Z M 6 9 L 6.01 9 M 10 9 L 10.01 9 M 14 9 L 14.01 9 M 18 9 L 18.01 9 M 6 12.5 L 6.01 12.5 M 18 12.5 L 18.01 12.5 M 10 12.5 L 14 12.5 M 7 16 L 17 16",
        "chip": "M 7 7 L 17 7 L 17 17 L 7 17 Z M 10 10 L 14 10 L 14 14 L 10 14 Z M 10 3 L 10 7 M 14 3 L 14 7 M 10 17 L 10 21 M 14 17 L 14 21 M 3 10 L 7 10 M 3 14 L 7 14 M 17 10 L 21 10 M 17 14 L 21 14"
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
