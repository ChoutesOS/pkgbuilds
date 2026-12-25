// SPDX-License-Identifier: GPL-3.0-or-later
// A place in the navigation pane, as in ChoutesOS Settings: 40 high, 6 px
// in from both sides, its glyph and its name. The place you are on has an
// accent tint and its name in accent; the violet-to-magenta pill beside
// it is drawn by the pane, so it can slide from one place to the next.
// With the pane narrow only the glyph shows, its name as a tooltip.
import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls as QQC2

T.AbstractButton {
    id: item

    // the glyph's name; "<glyph>-filled" is shown when selected
    property string glyph
    property bool selected: false
    // icons only (the narrow pane)
    property bool compact: false
    // a small mark beside the name: a number, or a download arrow while
    // something installs
    property int badgeCount: 0
    property bool busy: false
    // the key that comes here ("Ctrl+1"), shown in the tooltip
    property string shortcut

    QQC2.ToolTip.visible: hovered && (compact || shortcut !== "")
    QQC2.ToolTip.delay: compact ? 300 : 600
    QQC2.ToolTip.text: shortcut === "" ? text
                     : i18nc("@info:tooltip a place and its keyboard shortcut", "%1 (%2)", text, shortcut)

    implicitHeight: Theme.paneItemHeight
    leftInset: Theme.s3 - 2
    rightInset: Theme.s3 - 2
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.PageTab
    Accessible.name: text
    Accessible.selected: selected
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    background: Item {
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusControl
            color: item.down ? Theme.subtlePressed
                 : item.selected && !Theme.windows10 ? Qt.alpha(Theme.accent, Theme.night ? 0.18 : 0.12)
                 : item.hovered ? Theme.subtleHover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.durationFaster } }
        }
        FocusRing { shown: item.visualFocus }
    }

    contentItem: Item {
        Item {
            id: iconBox
            width: 20
            height: 20
            x: item.compact ? (parent.width - width) / 2 : Theme.s4
            anchors.verticalCenter: parent.verticalCenter
            // pressed, the icon gives a little
            scale: item.down ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: Theme.durationFaster } }

            Glyph {
                anchors.fill: parent
                name: item.glyph
                size: 20
                color: Theme.text
                opacity: item.selected ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
            }
            Glyph {
                anchors.fill: parent
                // the search icon of the narrow pane is never chosen and has no filled one
                name: item.glyph === "search" ? item.glyph : item.glyph + "-filled"
                size: 20
                color: Theme.accentText
                opacity: item.selected ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
            }

            Rectangle {
                id: badge
                visible: item.busy || item.badgeCount > 0
                height: 16
                width: item.busy ? 16 : Math.max(16, count.implicitWidth + 8)
                radius: 8
                x: parent.width - 7
                y: -5
                color: Theme.accent
                border.width: 2
                border.color: Theme.backdropSolid
                Text {
                    id: count
                    visible: !item.busy
                    anchors.centerIn: parent
                    text: item.badgeCount > 99 ? "99+" : item.badgeCount
                    font.family: "Inter"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Theme.textOnAccent
                }
                Glyph {
                    id: arrow
                    visible: item.busy
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "download"
                    size: 10
                    color: Theme.textOnAccent
                    // falls gently, like something arriving
                    SequentialAnimation on y {
                        running: item.busy && !Theme.animationsOff
                        loops: Animation.Infinite
                        NumberAnimation { from: 1; to: 4; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 4; to: 1; duration: 700; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Text {
            visible: !item.compact
            x: Theme.s4 + 20 + Theme.s4
            width: parent.width - x - Theme.s3
            anchors.verticalCenter: parent.verticalCenter
            text: item.text
            font: item.selected && !Theme.windows10 ? Theme.bodyStrong : Theme.body
            color: item.selected && !Theme.windows10 ? Theme.accentText : Theme.text
            elide: Text.ElideRight
            Accessible.ignored: true
        }
    }
}
