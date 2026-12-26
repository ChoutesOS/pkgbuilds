/*
    Rounded square with an icon, used in the headers and cards of the ChoutesOS applications.
    Since 5.5.14 a line icon sits white on a lit, coloured drop of glass (as the settings rows
    of rust-glass); an application icon sits on clear glass.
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

    // The colour of the drop: the accent, or the colour of the state.
    readonly property color fill: tile.tone === "success" ? (theme.dark ? "#2FBF79" : "#1E9E5F")
                                : tile.tone === "warning" ? (theme.dark ? "#E8A23A" : "#D68A12")
                                : tile.tone === "danger" ? (theme.dark ? "#F0506E" : "#D83A5C")
                                : tile.tone === "accent" ? theme.c.accent
                                : (theme.dark ? "#6E6A80" : "#8A8699")
    readonly property bool lit: tile.glyph !== ""
    readonly property color ink: lit ? "#FFFFFF" : theme.c.accentText

    width: size
    height: size
    radius: theme.windows10 ? 0 : Math.round(size * 0.28)
    color: lit ? tile.fill : theme.c.surfaceAlt
    border.width: 1
    border.color: lit ? Qt.lighter(tile.fill, 1.3) : theme.c.border
    Behavior on color { ColorAnimation { duration: 220 } }
    Behavior on border.color { ColorAnimation { duration: 220 } }

    // Light falls from above: the top of the drop shines, its foot is a little darker.
    Rectangle {
        anchors.fill: parent
        radius: tile.radius
        visible: tile.lit
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.28) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.04) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.12) }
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
        border.color: tile.fill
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
            lineWidth: 2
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
