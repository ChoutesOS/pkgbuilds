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
        Layout.minimumWidth: root.vertical ? -1 : Kirigami.Units.gridUnit * 12
        Layout.preferredWidth: Layout.minimumWidth
        Layout.minimumHeight: root.vertical ? Kirigami.Units.gridUnit * 2 : -1
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Search")
        Accessible.description: root.toolTipSubText
        onClicked: root.open()
        Keys.onReturnPressed: root.open()
        Keys.onEnterPressed: root.open()
        Keys.onSpacePressed: root.open()

        // The glass pill of the ChoutesOS taskbar.
        Rectangle {
            id: pill
            anchors.fill: parent
            anchors.topMargin: Math.round(parent.height * 0.16)
            anchors.bottomMargin: anchors.topMargin
            radius: height / 2
            color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b,
                           area.pressed ? 0.18 : area.containsMouse ? 0.13 : 0.08)
            border.width: area.activeFocus ? 2 : 1
            border.color: area.activeFocus ? Kirigami.Theme.highlightColor
                : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14)
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.vertical ? 0 : pill.height * 0.42
                anchors.rightMargin: anchors.leftMargin
                spacing: Kirigami.Units.smallSpacing * 1.5

                Kirigami.Icon {
                    Layout.alignment: root.vertical ? Qt.AlignCenter : Qt.AlignVCenter
                    Layout.fillWidth: root.vertical
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: Kirigami.Units.iconSizes.small
                    source: "search"
                    opacity: 0.8
                }
                PlasmaComponents3.Label {
                    visible: !root.vertical
                    Layout.fillWidth: true
                    text: i18n("Search")
                    opacity: 0.65
                    elide: Text.ElideRight
                }
            }
        }
    }
}
