/*
    The picture of the user (~/.face.icon or AccountsService), or the first letter of the name
    on the accent colour, as in Raye Settings.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Effects

Item {
    id: avatar
    property real size: 52
    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: theme.c.accent
        visible: picture.status !== Image.Ready
        Text {
            anchors.centerIn: parent
            text: (settings.user.name || "?").charAt(0).toUpperCase()
            color: theme.c.onAccent
            font.pixelSize: avatar.size * 0.42
            font.weight: Font.DemiBold
        }
    }
    Image {
        id: picture
        anchors.fill: parent
        source: settings.user.face ? "file://" + settings.user.face : ""
        sourceSize.width: avatar.size * 2
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: width / 2
        layer.enabled: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        visible: picture.status === Image.Ready
        source: picture
        maskEnabled: true
        maskSource: mask
    }
}
