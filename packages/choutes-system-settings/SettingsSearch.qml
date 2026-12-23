/*
    "Find a setting": the search box of Settings (on Home and above the menu).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls

Rectangle {
    id: box
    property alias text: field.text
    property bool large: false
    signal accepted()
    function focusEnd() {
        field.forceActiveFocus();
        field.cursorPosition = field.text.length;
    }

    implicitHeight: large ? 44 : 34
    radius: large ? height / 2 : 6
    color: theme.c.surface
    border.width: field.activeFocus ? 2 : 1
    border.color: field.activeFocus ? theme.c.accent : theme.c.border
    Behavior on border.color { ColorAnimation { duration: 150 } }

    SettingsGlyph {
        id: icon
        name: "search"
        size: large ? 18 : 15
        color: theme.c.textMuted
        anchors.left: parent.left
        anchors.leftMargin: large ? 16 : 10
        anchors.verticalCenter: parent.verticalCenter
    }
    Controls.TextField {
        id: field
        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: clear.left
        anchors.verticalCenter: parent.verticalCenter
        placeholderText: qsTr("Find a setting")
        placeholderTextColor: theme.c.textFaint
        color: theme.c.text
        selectionColor: theme.c.accent
        selectedTextColor: theme.c.onAccent
        font.pixelSize: large ? 15 : 13
        background: Item { }
        leftPadding: 0
        onAccepted: box.accepted()
        Keys.onEscapePressed: text = ""
    }
    SettingsGlyph {
        id: clear
        visible: field.text !== ""
        name: "close"
        size: 14
        color: theme.c.textMuted
        anchors.right: parent.right
        anchors.rightMargin: visible ? 12 : 0
        anchors.verticalCenter: parent.verticalCenter
        width: visible ? size : 0
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: field.text = "" }
    }
}
