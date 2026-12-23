/*
    Home of Settings, as in Raye Settings: you, the updates, "Find a setting", every part of
    Settings in cards, your device and its look.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls

Flickable {
    id: home
    contentWidth: width
    contentHeight: content.height + 64
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Controls.ScrollBar.vertical: Controls.ScrollBar { }

    property var about: backend.get("about") || ({})
    property var storage: backend.get("storage") || ({})
    Connections {
        target: backend
        function onChanged(part) {
            if (part === "storage") home.storage = backend.get("storage") || ({});
        }
    }
    function gb(bytes) { return Math.round((bytes || 0) / 1073741824) }

    Column {
        id: content
        width: Math.min(home.width - 80, 1040)
        x: (home.width - width) / 2
        y: 36
        spacing: 22
        opacity: 0
        transform: Translate { id: slide; y: 14 }
        Component.onCompleted: appear.start()
        ParallelAnimation {
            id: appear
            NumberAnimation { target: content; property: "opacity"; to: 1; duration: 300; easing.type: Easing.OutQuint }
            NumberAnimation { target: slide; property: "y"; to: 0; duration: 300; easing.type: Easing.OutQuint }
        }

        // You, and the two cards on the right.
        Item {
            width: parent.width
            height: 104
            Row {
                spacing: 18
                anchors.verticalCenter: parent.verticalCenter
                Avatar { size: 76; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Text { text: settings.user.name || ""; color: theme.c.text; font.pixelSize: 22; font.weight: Font.DemiBold }
                    Row {
                        spacing: 6
                        Text { text: (settings.user.login || "") + "@" + (settings.user.host || ""); color: theme.c.textMuted; font.pixelSize: 13 }
                        Text { text: "·"; color: theme.c.textMuted; font.pixelSize: 13 }
                        Text {
                            text: qsTr("Manage your account")
                            color: manage.containsMouse ? theme.c.accentHover : theme.c.accentText
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            MouseArea { id: manage; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: settings.go("accounts") }
                        }
                    }
                }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                visible: home.width > 1000
                Repeater {
                    model: [
                        { g: "refresh", t: qsTr("ChoutesOS Update"), d: qsTr("Updates of the system and your apps come through Software."), a: qsTr("Check for updates"), app: "updates" },
                        { g: "user", t: qsTr("Your info"), d: qsTr("Your name, picture and password."), a: qsTr("Change"), kcm: "kcm_users" }
                    ]
                    delegate: Rectangle {
                        id: side
                        required property var modelData
                        width: 270; height: 96; radius: 8
                        color: sideArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
                        border.width: 1; border.color: theme.c.border
                        SettingsSheen { radius: side.radius; hovered: sideArea.containsMouse; pointerX: sideArea.mouseX; pointerY: sideArea.mouseY }
                        SettingsGlyph { x: 16; y: 16; name: side.modelData.g; size: 22; color: theme.c.accentText }
                        Column {
                            x: 50; y: 14
                            width: parent.width - 64
                            spacing: 3
                            Text { text: side.modelData.t; color: theme.c.text; font.pixelSize: 13; font.weight: Font.DemiBold }
                            Text { width: parent.width; text: side.modelData.d; color: theme.c.textMuted; font.pixelSize: 12; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
                            Text { topPadding: 4; text: side.modelData.a; color: theme.c.accentText; font.pixelSize: 12; font.weight: Font.DemiBold }
                        }
                        MouseArea { id: sideArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: side.modelData.app ? backend.openApp(side.modelData.app) : settings.openKcm(side.modelData.kcm, side.modelData.t) }
                    }
                }
            }
        }

        SettingsSearch {
            large: true
            width: Math.min(parent.width * 0.6, 560)
            anchors.horizontalCenter: parent.horizontalCenter
            onTextChanged: if (text !== "") { settings.startSearch(text); text = ""; }
        }

        Grid {
            id: grid
            width: parent.width
            columns: width > 900 ? 4 : width > 640 ? 3 : 2
            spacing: 12
            readonly property real cell: (width - spacing * (columns - 1)) / columns
            Repeater {
                model: settings.pages.concat([
                    { id: "@updates", t: qsTr("ChoutesOS Update"), d: qsTr("Updates, through Software"), g: "refresh" },
                    { id: "display", t: qsTr("Display"), d: qsTr("Brightness, night light, resolution"), g: "monitor" },
                    { id: "about", t: qsTr("About"), d: qsTr("This computer and ChoutesOS"), g: "info" }
                ])
                delegate: HomeCard {
                    required property var modelData
                    width: grid.cell
                    glyph: modelData.g
                    title: modelData.t
                    subtitle: modelData.d
                    onClicked: modelData.id.charAt(0) === "@" ? backend.openApp(modelData.id.slice(1)) : settings.go(modelData.id)
                }
            }
        }

        Row {
            width: parent.width
            spacing: 12
            // Your device
            Rectangle {
                width: (parent.width - 12) / 2
                height: 160
                radius: 8
                color: theme.c.surface
                border.width: 1; border.color: theme.c.border
                Text { x: 16; y: 14; text: qsTr("Your device"); color: theme.c.text; font.pixelSize: 13; font.weight: Font.DemiBold }
                Row {
                    x: 16; y: 46
                    spacing: 14
                    Rectangle {
                        width: 44; height: 44; radius: 8
                        color: theme.c.accentSoft
                        SettingsGlyph { anchors.centerIn: parent; name: "monitor"; size: 24; color: theme.c.accentText }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { text: home.about.device || ""; color: theme.c.text; font.pixelSize: 14; font.weight: Font.DemiBold }
                        Text { text: [home.about.cpu, home.about.memory].filter(x => x).join(" · "); color: theme.c.textMuted; font.pixelSize: 12 }
                    }
                }
                Rectangle {
                    x: 16; y: 104
                    width: parent.width - 32; height: 4; radius: 2
                    color: theme.c.track
                    Rectangle {
                        height: parent.height; radius: 2
                        color: theme.c.accent
                        width: home.storage.total ? parent.width * (1 - home.storage.free / home.storage.total) : 0
                        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutQuint } }
                    }
                }
                Text { x: 16; y: 114; text: home.storage.total ? qsTr("%1 GB free of %2 GB").arg(home.gb(home.storage.free)).arg(home.gb(home.storage.total)) : ""; color: theme.c.textMuted; font.pixelSize: 12 }
                Text {
                    x: 16; y: 134
                    text: qsTr("View details")
                    color: details.containsMouse ? theme.c.accentHover : theme.c.accentText
                    font.pixelSize: 12; font.weight: Font.DemiBold
                    MouseArea { id: details; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: settings.go("about") }
                }
            }
            // Make it yours
            Rectangle {
                width: (parent.width - 12) / 2
                height: 160
                radius: 8
                color: theme.c.surface
                border.width: 1; border.color: theme.c.border
                Text { x: 16; y: 14; text: qsTr("Make it yours"); color: theme.c.text; font.pixelSize: 13; font.weight: Font.DemiBold }
                Row {
                    x: 16; y: 40
                    spacing: 10
                    SchemePreview { dark: true; width: 110 }
                    SchemePreview { dark: false; width: 110 }
                }
                Text {
                    x: 16; y: 134
                    text: qsTr("Browse colours and backgrounds")
                    color: browse.containsMouse ? theme.c.accentHover : theme.c.accentText
                    font.pixelSize: 12; font.weight: Font.DemiBold
                    MouseArea { id: browse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: settings.go("personalization") }
                }
            }
        }
    }
}
