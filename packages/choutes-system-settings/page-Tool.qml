/*
    A system tool of ChoutesOS inside Settings (Drivers, Cleaner, Restore points, Reset, Windows
    apps, Secure Boot): the title with the way back, and the tool itself under it. choutes-apps
    draws the tool (backend.embedTool), the same pages that were windows of their own before 5.5.20.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

Item {
    id: page
    anchors.fill: parent
    readonly property string tool: settings.page
    readonly property string parentPage: settings.sectionOf(tool)
    readonly property string parentTitle: settings.titleOf(parentPage)
    // From one tool to another the page stays (the same file): the tool in it changes.
    property string shown: ""
    function show() {
        if (shown !== "")
            backend.releaseTool(shown);
        shown = settings.tools.indexOf(tool) >= 0 ? tool : "";
        if (shown !== "")
            backend.embedTool(shown, host);
    }
    Component.onCompleted: show()
    onToolChanged: show()
    Component.onDestruction: if (shown !== "") backend.releaseTool(shown)

    Row {
        id: header
        x: 32
        y: 28
        height: 52
        spacing: 12
        Rectangle {
            width: 32; height: 32; radius: 6
            anchors.verticalCenter: parent.verticalCenter
            color: backArea.containsMouse ? theme.c.surfaceHover : "transparent"
            SettingsGlyph { anchors.centerIn: parent; name: "arrowLeft"; size: 18; color: theme.c.text }
            MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: settings.go(page.parentPage || "home") }
        }
        Text {
            visible: page.parentTitle !== ""
            text: page.parentTitle
            color: parentArea.containsMouse ? theme.c.text : theme.c.textMuted
            font.pixelSize: 28
            anchors.verticalCenter: parent.verticalCenter
            MouseArea { id: parentArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: settings.go(page.parentPage) }
        }
        SettingsGlyph {
            visible: page.parentTitle !== ""
            name: "chevronRight"; size: 20; color: theme.c.textMuted
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: settings.titleOf(page.tool)
            color: theme.c.text
            font.pixelSize: 28
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // The tool: its line, its parts and its cards, as choutes-apps draws them.
    Item {
        id: host
        objectName: "toolHost"
        x: 32
        anchors.top: header.bottom
        anchors.topMargin: 12
        anchors.bottom: parent.bottom
        width: Math.min(page.width - 44, 1112)
    }

    Text {
        anchors.centerIn: host
        visible: host.children.length === 0
        text: qsTr("This tool could not be opened.")
        color: theme.c.textMuted
        font.pixelSize: 14
    }
}
