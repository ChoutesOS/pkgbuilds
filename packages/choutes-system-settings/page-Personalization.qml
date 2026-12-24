/*
    Personalization: ChoutesOS Dark or Light, the accent colour, the background picture, and the
    other looks of the desktop (themes, lock screen, fonts, icons, cursors) in their own windows.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("Personalization")

    property var wallpapers: backend.get("wallpapers") || []
    property string accent: backend.accent
    Connections {
        target: backend
        function onChanged(part) { if (part === "wallpapers") page.wallpapers = backend.get("wallpapers") || [] }
    }

    SettingsSection { text: qsTr("Colour mode") }
    Rectangle {
        width: parent.width
        height: 130
        radius: 6
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        Row {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            SchemePreview { dark: true; width: 160; height: 104 }
            SchemePreview { dark: false; width: 160; height: 104 }
        }
    }

    SettingsSection { text: qsTr("Accent colour") }
    SettingsRow {
        glyph: "palette"
        title: qsTr("Accent colour")
        subtitle: qsTr("Buttons, switches, folders and highlights")
        Repeater {
            model: backend.accents
            delegate: Rectangle {
                id: dot
                required property string modelData
                readonly property bool current: page.accent.toUpperCase() === modelData.toUpperCase()
                width: 26; height: 26; radius: 13
                anchors.verticalCenter: parent.verticalCenter
                color: modelData
                border.width: current ? 2 : 0
                border.color: theme.c.text
                scale: dotArea.containsMouse ? 1.15 : 1
                Behavior on scale { SpringAnimation { spring: 5; damping: 0.55; epsilon: 0.002 } }
                SettingsGlyph { anchors.centerIn: parent; visible: dot.current; name: "check"; size: 14; color: "#FFFFFF" }
                MouseArea { id: dotArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { page.accent = dot.modelData; backend.setAccent(dot.modelData) } }
            }
        }
    }

    SettingsRow {
        glyph: "layers"
        title: qsTr("Transparency (rust-glass)")
        subtitle: qsTr("See-through glass in Settings, Software and the other ChoutesOS apps. Off: plain, solid windows")
        SettingsSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: theme.glass
            onToggled: value => theme.setGlass(value)
        }
    }

    SettingsSection { text: qsTr("Background"); visible: page.wallpapers.length > 0 }
    Rectangle {
        visible: page.wallpapers.length > 0
        width: parent.width
        height: grid.height + 28
        radius: 6
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        Grid {
            id: grid
            x: 14; y: 14
            width: parent.width - 28
            columns: Math.max(2, Math.floor((width + 10) / 170))
            spacing: 10
            readonly property real cell: (width - spacing * (columns - 1)) / columns
            Repeater {
                model: page.wallpapers
                delegate: Rectangle {
                    id: pic
                    required property string modelData
                    width: grid.cell
                    height: width * 9 / 16
                    radius: 6
                    color: theme.c.surfaceAlt
                    border.width: picArea.containsMouse ? 2 : 1
                    border.color: picArea.containsMouse ? theme.c.accent : theme.c.border
                    clip: true
                    scale: picArea.pressed ? 0.97 : 1
                    Behavior on scale { SpringAnimation { spring: 5; damping: 0.55; epsilon: 0.002 } }
                    Image {
                        anchors.fill: parent
                        anchors.margins: 2
                        source: pic.modelData.indexOf("/") === 0 ? "file://" + pic.modelData : ""
                        sourceSize.width: 320
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    MouseArea { id: picArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: backend.setWallpaper(pic.modelData) }
                }
            }
        }
    }
    Related { section: "personalization"; heading: qsTr("More looks") }
}
