// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted for ChoutesOS from the administrator prompt by techoraye.
// A square icon button: the corner bar buttons (40 x 40, 20 px icon), and
// the eye and arrow of the password field.
//
// iconName is an icon of the prompt (ChoutesPalette.icon); text replaces the
// icon. accentHover fills it with the accent on hover, like the submit arrow.
import QtQuick
import QtQuick.Templates as T

T.AbstractButton {
    id: button

    property string iconName: ""
    property int size: 40
    property int iconSize: 20
    property bool accentHover: false
    property int radius: ChoutesPalette.controlRadius
    property string accessibleName: text

    implicitWidth: Math.max(size, label.visible ? label.implicitWidth + 16 : 0)
    implicitHeight: size
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true

    Accessible.role: Accessible.Button
    Accessible.name: accessibleName

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    contentItem: Item {
        Image {
            anchors.centerIn: parent
            visible: button.iconName !== ""
            source: button.iconName !== "" ? ChoutesPalette.icon(button.iconName) : ""
            sourceSize: Qt.size(button.iconSize, button.iconSize)
            width: button.iconSize
            height: button.iconSize
            opacity: button.enabled ? 1.0 : 0.4
        }
        ShadowText {
            id: label
            anchors.centerIn: parent
            visible: button.iconName === "" && button.text !== ""
            text: button.text
            shadow: false
            font.pixelSize: Math.round(14 * ChoutesPalette.textScale)
            font.weight: Font.DemiBold
            opacity: button.enabled ? 1.0 : 0.4
        }
    }

    background: Rectangle {
        radius: button.radius
        color: {
            if (button.accentHover && button.enabled && (button.hovered || button.pressed))
                return button.pressed ? ChoutesPalette.accentPressed : ChoutesPalette.accent
            if (button.pressed)
                return ChoutesPalette.pressFill
            if (button.hovered || button.checked)
                return ChoutesPalette.hoverFill
            return "transparent"
        }
        border.width: button.visualFocus ? ChoutesPalette.focusWidth : 0
        border.color: ChoutesPalette.focus

        Behavior on color {
            ColorAnimation { duration: Motion.fast }
        }
    }
}
