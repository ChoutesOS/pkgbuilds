/*
    A page of Settings: the title (with the way back, as "System > Display") and the rows under
    it, in a column that scrolls. The rows come in with the rust-glass fade.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls

Flickable {
    id: page
    property string title: ""
    property string parentTitle: ""     // "System" for System > Display
    property string parentPage: ""
    default property alias rows: column.data

    anchors.fill: parent
    contentWidth: width
    contentHeight: header.height + column.height + 60
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Controls.ScrollBar.vertical: Controls.ScrollBar { }

    Row {
        id: header
        x: 32
        y: 28
        height: 52
        spacing: 12
        Rectangle {
            id: back
            visible: page.parentPage !== ""
            width: 32; height: 32; radius: 6
            anchors.verticalCenter: parent.verticalCenter
            color: backArea.containsMouse ? theme.c.surfaceHover : "transparent"
            SettingsGlyph { anchors.centerIn: parent; name: "arrowLeft"; size: 18; color: theme.c.text }
            MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: settings.go(page.parentPage) }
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
            text: page.title
            color: theme.c.text
            font.pixelSize: 28
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    Column {
        id: column
        x: 32
        y: header.y + header.height + 16
        width: Math.min(page.width - 64, 1000)
        spacing: 4
        opacity: 0
        transform: Translate { id: slide; y: 12 }
        Component.onCompleted: appear.start()
        ParallelAnimation {
            id: appear
            NumberAnimation { target: column; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutQuint }
            NumberAnimation { target: slide; property: "y"; to: 0; duration: 250; easing.type: Easing.OutQuint }
        }
    }
}
