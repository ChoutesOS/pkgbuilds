/*
    Rounded square with an icon, used in the headers and cards of the ChoutesOS applications.
    "glyph" names a ChoutesOS line icon (ChoutesGlyph.qml); "iconName" an icon of the icon
    theme, used for application icons. tone: accent, success, warning, danger, or neutral.
    "spinning" turns the icon while something runs; "pulse" lets the tile breathe.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: tile
    property string glyph
    property string iconName
    property string fallback: "application-x-executable"
    property string tone: "neutral"
    property int size: 44
    property bool spinning: false
    property bool pulse: false

    readonly property color ink: tile.tone === "success" ? theme.c.successText
                               : tile.tone === "warning" ? theme.c.warningText
                               : tile.tone === "danger" ? theme.c.dangerText
                               : tile.tone === "accent" ? "#FFFFFF"
                               : theme.c.accentText

    width: size
    height: size
    radius: Math.round(size * 0.3)
    color: tile.tone === "success" ? theme.c.successSoft
         : tile.tone === "warning" ? theme.c.warningSoft
         : tile.tone === "danger" ? theme.c.dangerSoft
         : tile.tone === "accent" ? theme.c.accentSoft
         : theme.c.raised
    border.width: 1
    border.color: tile.tone === "success" ? theme.c.successBorder
                : tile.tone === "warning" ? theme.c.warningBorder
                : tile.tone === "danger" ? theme.c.dangerBorder
                : tile.tone === "accent" ? theme.c.accentSoftBorder
                : theme.c.border
    Behavior on color { ColorAnimation { duration: 220 } }
    Behavior on border.color { ColorAnimation { duration: 220 } }

    // Accent tiles: the purple of the logo, from light to deep, with a white icon (as the installer).
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        visible: tile.tone === "accent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: theme.c.accentHover }
            GradientStop { position: 1.0; color: theme.c.accentDeep }
        }
    }
    // A soft ring that grows and fades while "pulse" is on.
    Rectangle {
        id: ring
        anchors.centerIn: parent
        width: parent.width
        height: parent.height
        radius: parent.radius
        color: "transparent"
        border.width: 2
        border.color: tile.ink
        opacity: 0
        visible: tile.pulse
        ParallelAnimation {
            running: tile.pulse && tile.visible
            loops: Animation.Infinite
            NumberAnimation { target: ring; property: "scale"; from: 1; to: 1.35; duration: 1400; easing.type: Easing.OutCubic }
            NumberAnimation { target: ring; property: "opacity"; from: 0.45; to: 0; duration: 1400; easing.type: Easing.OutCubic }
        }
    }

    Item {
        id: holder
        anchors.centerIn: parent
        width: Math.round(tile.size * 0.5)
        height: width
        // The icon itself never turns, so it is always upright. While "spinning" is on, a
        // turning copy is shown in its place.
        ChoutesGlyph {
            anchors.centerIn: parent
            visible: tile.glyph !== "" && !tile.spinning
            name: tile.glyph
            size: parent.width
            color: tile.ink
        }
        ChoutesGlyph {
            id: turning
            anchors.centerIn: parent
            visible: tile.glyph !== "" && tile.spinning
            name: tile.glyph
            size: parent.width
            color: tile.ink
            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 1100
                loops: Animation.Infinite
                running: tile.spinning && tile.visible
            }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            visible: tile.glyph === ""
            width: Math.round(tile.size * 0.62)
            height: width
            source: tile.iconName
            fallback: tile.fallback
        }
    }
}
