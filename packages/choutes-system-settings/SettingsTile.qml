/*
    The small square with an icon in the accent colour, as in Raye Settings (Home cards, menu).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: tile
    property string glyph: "settings"
    property real size: 32
    width: size
    height: size
    radius: size * 0.25
    color: theme.c.accent
    SettingsGlyph {
        anchors.centerIn: parent
        name: tile.glyph
        size: tile.size * 0.56
        color: theme.c.onAccent
    }
}
