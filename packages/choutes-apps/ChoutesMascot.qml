/*
    The ChoutesOS mascot, the stick figure (its head is the dot of the "j"), in one of its
    scenes: hello, presents, repair, gamer, reader, sleepy, party, delivery, explorer, coder, oops,
    guard, guide. Still pictures (the stick figure moves only in the boot splash and while loading),
    on a light round badge so that it reads on every background.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: mascot
    property string scene: "hello"
    property int size: 160
    property bool badge: true
    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        visible: mascot.badge
        radius: width / 2
        color: "#F6F2FC"
        border.width: 3
        border.color: "#FFFFFF"
    }
    Image {
        anchors.fill: parent
        anchors.margins: mascot.badge ? Math.round(mascot.size * 0.03) : 0
        source: Qt.resolvedUrl("mascot/" + mascot.scene + ".png")
        sourceSize.width: 640
        sourceSize.height: 640
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }
}
