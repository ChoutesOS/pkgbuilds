/*
    The small square with an icon in the accent colour (Home cards, menu).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: tile
    property string glyph: "settings"
    property real size: 32
    property bool spinning: false      // only the icon turns, the square stays still
    width: size
    height: size
    radius: size * 0.25
    color: theme.c.accent
    SettingsGlyph {
        id: icon
        anchors.centerIn: parent
        name: tile.glyph
        size: tile.size * 0.56
        color: theme.c.onAccent
        RotationAnimator on rotation { running: tile.spinning; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
        // a stopped turn leaves the icon upright
        Connections { target: tile; function onSpinningChanged() { if (!tile.spinning) icon.rotation = 0 } }
    }
}
