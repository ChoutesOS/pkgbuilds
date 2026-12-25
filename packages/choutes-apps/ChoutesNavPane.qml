/*
    The navigation pane of the ChoutesOS applications, the one of ChoutesOS Settings: on the
    window colour, the application's icon and name, its parts, and Settings at the bottom. The
    chosen part has an accent tint and its name in accent, with the violet-to-magenta pill; the
    tint slides to the next part with a spring and stretches while it moves (rust-glass; a plain
    slide with the Rust-glass effect off in Settings). Beside it, the layer the page sits on, its
    top left corner round, as the page layer of Settings.
    Used by ChoutesFrame, and on its own by windows with their own page (Drivers).
    sections: [{label, glyph}]; current: the part shown; chosen(index) when one is clicked.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Rectangle {
    id: nav
    property string appName
    property url appIcon
    property string appGlyph: "apps"
    property var sections: []
    property int current: 0
    property bool settings: true
    signal chosen(int index)

    color: "transparent"

    // The page layer of Settings, drawn here so every window with this pane has it: right of the
    // pane to the window edge, behind the page (the backdrop is further back, z -1).
    Rectangle {
        parent: nav.parent
        z: -0.5
        x: nav.x + nav.width
        y: nav.y
        width: parent ? parent.width - x + radius : 0
        height: parent ? parent.height - y + radius : 0
        radius: theme.windows10 ? 0 : 16
        color: theme.c.surfaceAlt
        border.width: 1
        border.color: theme.c.border
    }

    // The application: icon and name (as the user card at the top of ChoutesOS Settings).
    Row {
        id: appRow
        x: 16
        y: 12
        height: 28
        spacing: 12
        Item {
            width: 28
            height: 28
            Image {
                id: iconImage
                anchors.fill: parent
                source: nav.appIcon
                sourceSize.width: 68
                sourceSize.height: 68
                smooth: true
                visible: status === Image.Ready
                // Not every application ships its icon beside its QML; the theme copy always is.
                onStatusChanged: {
                    var name = String(nav.appIcon).split("/").pop();
                    var themed = "file:///usr/share/icons/hicolor/scalable/apps/" + name;
                    if (status === Image.Error && name !== "" && String(source) !== themed)
                        source = themed;
                }
            }
            ChoutesIconTile {
                anchors.fill: parent
                visible: iconImage.status !== Image.Ready
                size: 28
                glyph: nav.appGlyph
                tone: "accent"
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: nav.width - 16 - 28 - 12 - 16
            text: nav.appName
            color: theme.c.text
            font.family: "Inter"
            font.pointSize: 10
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
    }

    // The parts of the page.
    Item {
        id: navList
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: appRow.bottom
        anchors.topMargin: 20
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        height: nav.sections.length * 42

        // The selection: an accent tint that slides with a spring and stretches while it moves.
        Rectangle {
            id: blob
            visible: nav.sections.length > 0 && nav.current >= 0
            readonly property real target: nav.current * 42
            property real centre: target
            Behavior on centre { SpringAnimation { spring: theme.glass ? 3.2 : 30; damping: theme.glass ? 0.32 : 1; epsilon: 0.2 } }
            readonly property real stretch: theme.glass ? Math.min(14, Math.abs(target - centre) * 0.4) : 0
            x: 0
            y: centre - stretch / 2
            width: parent.width
            height: 40 + stretch
            radius: theme.windows10 ? 0 : 10
            // the Windows 10 look: no tint, only the full-height bar
            color: theme.windows10 ? "transparent" : Qt.alpha(theme.c.accent, theme.dark ? 0.18 : 0.12)
            Rectangle {
                // the violet-to-magenta pill of Settings (plain accent with the effect off)
                x: theme.windows10 ? 0 : 3
                anchors.verticalCenter: parent.verticalCenter
                width: theme.windows10 ? 4 : 3
                height: theme.windows10 ? parent.height : 18 + blob.stretch * 0.6
                radius: theme.windows10 ? 0 : 1.5
                gradient: Gradient {
                    GradientStop { position: 0; color: theme.c.accent }
                    GradientStop { position: 1; color: theme.glass && !theme.windows10 ? Qt.tint(theme.c.accent, "#8cc040ff") : theme.c.accent }
                }
            }
        }

        Repeater {
            model: nav.sections
            delegate: Rectangle {
                id: navItem
                required property var modelData
                required property int index
                readonly property bool chosen: nav.current === index
                y: index * 42
                width: navList.width
                height: 40
                radius: theme.windows10 ? 0 : 10
                color: navHover.hovered && !chosen ? theme.c.surfaceHover : "transparent"
                Behavior on color { ColorAnimation { duration: 167 } }
                ChoutesGlyph {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    name: navItem.modelData.glyph || "dot"
                    size: 18
                    lineWidth: 1.8
                    color: navItem.chosen ? theme.c.accentText : theme.c.text
                }
                Text {
                    x: 44
                    width: parent.width - 52
                    anchors.verticalCenter: parent.verticalCenter
                    text: navItem.modelData.label
                    color: navItem.chosen && !theme.windows10 ? theme.c.accentText : theme.c.text
                    font.family: "Inter"
                    font.pointSize: 10
                    font.weight: navItem.chosen && !theme.windows10 ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }
                HoverHandler { id: navHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: nav.chosen(navItem.index) }
            }
        }
    }

    // Settings and About of the application, at the bottom of the pane.
    ChoutesSettingsButton {
        visible: nav.settings
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 14
        anchors.bottomMargin: 14
        appTitle: nav.appName
    }
}
