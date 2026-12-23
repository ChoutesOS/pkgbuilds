/*
    A drop-down list of Settings (scale, resolution, time zone, ...): a small button with the
    choice, and a list that opens under it with the rust-glass fade and slide.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls

Rectangle {
    id: box
    property var model: []          // texts
    property int currentIndex: -1
    property string emptyText: ""
    signal activated(int index)

    implicitWidth: Math.max(150, Math.min(260, label.implicitWidth + 52))
    implicitHeight: 32
    radius: 6
    color: area.pressed ? theme.c.btnPressed : area.containsMouse ? theme.c.btnHover : theme.c.btnBg
    border.width: 1
    border.color: popup.opened ? theme.c.accent : theme.c.btnBorder
    Behavior on color { ColorAnimation { duration: 120 } }

    SettingsSheen { radius: box.radius; hovered: area.containsMouse; pointerX: area.mouseX; pointerY: area.mouseY; rim: false }
    Text {
        id: label
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: chevron.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: box.currentIndex >= 0 && box.currentIndex < box.model.length ? box.model[box.currentIndex] : box.emptyText
        color: theme.c.text
        font.pixelSize: 13
        elide: Text.ElideRight
    }
    SettingsGlyph {
        id: chevron
        name: "chevronDown"
        size: 14
        color: theme.c.textMuted
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        rotation: popup.opened ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: popup.opened ? popup.close() : popup.open()
    }

    Controls.Popup {
        id: popup
        y: box.height + 4
        width: Math.max(box.width, 180)
        height: Math.min(list.contentHeight + 10, 320)
        padding: 5
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 250; easing.type: Easing.OutQuint }
            NumberAnimation { property: "y"; from: box.height - 4; to: box.height + 4; duration: 250; easing.type: Easing.OutQuint }
        }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 150 } }
        onOpened: list.positionViewAtIndex(Math.max(0, box.currentIndex), ListView.Center)
        background: Rectangle {
            radius: 8
            color: theme.c.popup
            border.width: 1
            border.color: theme.c.borderStrong
        }
        contentItem: ListView {
            id: list
            clip: true
            model: box.model
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar { policy: list.contentHeight > list.height ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff }
            delegate: Rectangle {
                required property int index
                required property string modelData
                width: ListView.view.width
                height: 32
                radius: 5
                color: itemArea.containsMouse ? theme.c.surfaceHover : index === box.currentIndex ? theme.c.accentSoft : "transparent"
                Rectangle {
                    visible: index === box.currentIndex
                    width: 3; height: 14; radius: 2
                    color: theme.c.accent
                    anchors.left: parent.left
                    anchors.leftMargin: 3
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: theme.c.text
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: itemArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { popup.close(); if (index !== box.currentIndex) box.activated(index) }
                }
            }
        }
    }
}
