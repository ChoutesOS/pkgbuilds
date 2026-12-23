// SPDX-License-Identifier: GPL-2.0-or-later
// ChoutesOS Search: the search bar of the taskbar, next to the menu. A click (or Enter) opens
// the search of Plasma (KRunner), which finds apps, files, settings and more.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: "search"
    toolTipMainText: i18n("Search")
    toolTipSubText: i18n("Find apps, files and settings")
    Plasmoid.onActivated: open()

    P5Support.DataSource {
        id: run
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }

    function open() {
        run.connectSource("krunner");
    }

    // Plasma always shows the full representation of an applet that has no other, so the
    // search bar itself is the full representation.
    fullRepresentation: MouseArea {
        id: area
        hoverEnabled: true
        activeFocusOnTab: true
        Layout.minimumWidth: root.vertical ? -1 : Kirigami.Units.gridUnit * 14
        Layout.preferredWidth: Layout.minimumWidth
        Layout.minimumHeight: root.vertical ? Kirigami.Units.gridUnit * 2 : -1
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Search")
        Accessible.description: root.toolTipSubText
        onClicked: root.open()
        Keys.onReturnPressed: root.open()
        Keys.onEnterPressed: root.open()
        Keys.onSpacePressed: root.open()

        // rust-glass motion: the bar sinks a little under the finger and springs back.
        scale: area.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }

        // The glow of the ChoutesOS purple around the bar while the pointer is on it.
        Rectangle {
            anchors.fill: pill
            anchors.margins: -2
            radius: height / 2
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g,
                                  Kirigami.Theme.highlightColor.b, 0.22)
            opacity: area.containsMouse || area.activeFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
        }

        // The glass bar: lighter at the top, like the rest of the ChoutesOS desktop.
        Rectangle {
            id: pill
            anchors.fill: parent
            anchors.topMargin: Math.round(parent.height * 0.14)
            anchors.bottomMargin: anchors.topMargin
            radius: height / 2
            readonly property color ink: Kirigami.Theme.textColor
            property real lift: area.pressed ? 0.20 : area.containsMouse ? 0.15 : 0.09
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, pill.lift + 0.05) }
                GradientStop { position: 1; color: Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, pill.lift - 0.03) }
            }
            border.width: 1
            border.color: area.containsMouse || area.activeFocus
                ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.7)
                : Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, 0.16)
            Behavior on border.color { ColorAnimation { duration: Kirigami.Units.longDuration } }
            Behavior on lift { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.vertical ? 0 : pill.height * 0.36
                anchors.rightMargin: root.vertical ? 0 : pill.height * 0.18
                spacing: Kirigami.Units.smallSpacing * 2

                // The search glass in the ChoutesOS purple; it turns a little on hover.
                Kirigami.Icon {
                    Layout.alignment: root.vertical ? Qt.AlignCenter : Qt.AlignVCenter
                    Layout.fillWidth: root.vertical
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: Kirigami.Units.iconSizes.small
                    source: "search"
                    isMask: true
                    color: Kirigami.Theme.highlightColor
                    rotation: area.containsMouse ? -12 : 0
                    scale: area.containsMouse ? 1.12 : 1
                    Behavior on rotation { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }
                    Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }
                }
                PlasmaComponents3.Label {
                    visible: !root.vertical
                    Layout.fillWidth: true
                    text: i18n("Search apps and files")
                    font.weight: Font.Medium
                    font.letterSpacing: 0.2
                    opacity: area.containsMouse ? 0.9 : 0.7
                    elide: Text.ElideRight
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
                }
                // The keys that open the same search from anywhere (KRunner).
                Rectangle {
                    visible: !root.vertical
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: keys.implicitWidth + Kirigami.Units.smallSpacing * 3
                    implicitHeight: pill.height - Kirigami.Units.smallSpacing * 2
                    radius: height / 2
                    color: Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, 0.10)
                    PlasmaComponents3.Label {
                        id: keys
                        anchors.centerIn: parent
                        text: i18nc("keyboard shortcut", "Alt Space")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.6
                    }
                }
            }
        }
    }
}
