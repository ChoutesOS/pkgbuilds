/*
    The navigation pane of the ChoutesOS applications since 5.5.14, as in Raye Linux Settings and
    Task Manager (github.com/Raye-Linux): the application's icon and name, its parts, and Settings
    at the bottom. The selection is a pane of glass that slides to the chosen part with a spring
    and stretches while it moves (rust-glass); the accent pill of Raye Linux rides on it.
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

    radius: 18
    color: theme.c.surfaceAlt
    border.width: 1
    border.color: theme.c.border
    ChoutesSheen { radius: nav.radius }

    // The application: icon and name (as the user card at the top of Raye Linux Settings).
    Row {
        id: appRow
        x: 16
        y: 18
        spacing: 12
        Item {
            width: 34
            height: 34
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
                size: 34
                glyph: nav.appGlyph
                tone: "accent"
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: nav.width - 16 - 34 - 12 - 16
            text: nav.appName
            color: theme.c.text
            font.family: "Inter"
            font.pixelSize: 15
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
        anchors.topMargin: 22
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        height: nav.sections.length * 42

        // The selection: glass that slides with a spring and stretches while it moves.
        Rectangle {
            id: blob
            visible: nav.sections.length > 0 && nav.current >= 0
            readonly property real target: nav.current * 42
            property real centre: target
            Behavior on centre { SpringAnimation { spring: 3.2; damping: 0.32; epsilon: 0.2 } }
            readonly property real stretch: Math.min(14, Math.abs(target - centre) * 0.4)
            x: 0
            y: centre - stretch / 2
            width: parent.width
            height: 40 + stretch
            radius: 10
            color: theme.c.raised
            border.width: 1
            border.color: theme.c.borderStrong
            Rectangle {
                // the accent pill of Raye Linux
                x: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 16 + blob.stretch * 0.6
                radius: 1.5
                color: theme.c.accent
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
                radius: 10
                color: navHover.hovered && !chosen ? theme.c.surfaceHover : "transparent"
                Behavior on color { ColorAnimation { duration: 167 } }
                ChoutesGlyph {
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    name: navItem.modelData.glyph || "dot"
                    size: 18
                    lineWidth: 1.8
                    color: navItem.chosen ? theme.c.accentText : theme.c.textMuted
                }
                Text {
                    x: 48
                    width: parent.width - 56
                    anchors.verticalCenter: parent.verticalCenter
                    text: navItem.modelData.label
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 14
                    font.weight: navItem.chosen ? Font.DemiBold : Font.Normal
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
