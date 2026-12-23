/*
    A KDE settings module inside Settings (Mouse, Keyboard, Users, Fonts...): the title with the
    way back, the module itself, and Reset, Defaults and Apply under it when the module saves on
    Apply.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.choutes.settings
import ".."

Item {
    id: page
    anchors.fill: parent
    readonly property string parentPage: settings.kcmFrom
    readonly property string parentTitle: settings.titleOf(settings.kcmFrom)
    Component.onCompleted: settings.moduleView = view
    Component.onDestruction: if (settings.moduleView === view) settings.moduleView = null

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
                onClicked: view.depth > 1 ? view.back() : settings.go(page.parentPage) }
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
            text: settings.kcmTitle || view.title
            color: view.depth > 1 ? (titleArea.containsMouse ? theme.c.text : theme.c.textMuted) : theme.c.text
            font.pixelSize: 28
            font.weight: view.depth > 1 ? Font.Normal : Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
            MouseArea { id: titleArea; anchors.fill: parent; enabled: view.depth > 1; hoverEnabled: true
                cursorShape: Qt.PointingHandCursor; onClicked: { while (view.depth > 1) view.back(); } }
        }
        SettingsGlyph {
            visible: view.depth > 1 && view.pageTitle !== ""
            name: "chevronRight"; size: 20; color: theme.c.textMuted
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: view.depth > 1 && view.pageTitle !== ""
            text: view.pageTitle
            color: theme.c.text
            font.pixelSize: 28
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // The module, on a card like the rows of the other pages.
    Rectangle {
        id: card
        x: 32
        anchors.top: header.bottom
        anchors.topMargin: 16
        anchors.bottom: footer.visible ? footer.top : parent.bottom
        anchors.bottomMargin: footer.visible ? 12 : 24
        width: Math.min(page.width - 64, 1100)
        radius: 8
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
        clip: true
        opacity: 0
        transform: Translate { id: slide; y: 12 }
        Component.onCompleted: appear.start()
        ParallelAnimation {
            id: appear
            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutQuint }
            NumberAnimation { target: slide; property: "y"; to: 0; duration: 250; easing.type: Easing.OutQuint }
        }

        KcmView {
            id: view
            objectName: "kcmView"
            anchors.fill: parent
            anchors.margins: 1
            name: settings.kcm
            args: settings.kcmArgs
        }
        Column {
            visible: view.error !== ""
            anchors.centerIn: parent
            spacing: 10
            width: Math.min(parent.width - 48, 460)
            SettingsGlyph { anchors.horizontalCenter: parent.horizontalCenter; name: "info"; size: 28; color: theme.c.textMuted }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: view.error
                color: theme.c.textMuted
                font.pixelSize: 14
            }
        }
    }

    Row {
        id: footer
        visible: view.ready && (view.hasApply || view.hasDefaults)
        anchors.right: card.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        height: 32
        spacing: 8
        SettingsButton { visible: view.hasDefaults; text: qsTr("Defaults"); enabled: !view.representsDefaults; onClicked: view.defaults() }
        SettingsButton { visible: view.hasApply; text: qsTr("Reset"); enabled: view.needsSave; onClicked: view.reset() }
        SettingsButton { visible: view.hasApply; text: qsTr("Apply"); primary: true; enabled: view.needsSave; onClicked: view.apply() }
    }
}
