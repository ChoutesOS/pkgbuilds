// SPDX-License-Identifier: GPL-2.0-or-later
// ChoutesOS Search: the search bar of the taskbar, next to the menu. A click on the bar, or
// Alt+Space (not written on the bar), opens the search right above the bar: type, and apps, settings, files and more
// show as you type; the arrow keys choose, Enter opens. Nothing opens at the top of the screen.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    property string query: ""

    preferredRepresentation: compactRepresentation
    switchWidth: 0
    switchHeight: 0
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: "search"
    toolTipMainText: i18n("Search")
    toolTipSubText: i18n("Find apps, files and settings")
    hideOnWindowDeactivate: true

    onExpandedChanged: {
        if (!expanded) {
            query = "";
        }
    }

    // ChoutesOS has no Edit Mode: the desktop and the taskbar change only in ChoutesOS Settings.
    // The "Enter Edit Mode" entry of the widgets on the desktop is hidden, and Edit Mode, if
    // anything turns it on (a shortcut, an old menu), is turned off again at once.
    readonly property var corona: Plasmoid.containment ? Plasmoid.containment.corona : null
    readonly property var editAction: corona ? corona.action("edit mode") : null
    function noEditMode() {
        if (editAction && (editAction.visible || editAction.enabled)) {
            editAction.visible = false;
            editAction.enabled = false;
        }
        if (corona && corona.editMode) {
            corona.editMode = false;
        }
    }
    onEditActionChanged: noEditMode()
    Component.onCompleted: noEditMode()
    Connections {
        target: root.corona
        function onEditModeChanged() { root.noEditMode(); }
    }
    Connections {
        target: root.editAction
        function onVisibleChanged() { root.noEditMode(); }
        function onEnabledChanged() { root.noEditMode(); }
    }

    Kicker.RunnerModel {
        id: runner
        query: root.query
        appletInterface: root
        mergeResults: true
    }

    // The bar on the taskbar.
    compactRepresentation: MouseArea {
        id: area
        hoverEnabled: true
        activeFocusOnTab: true
        Layout.minimumWidth: root.vertical ? -1 : Kirigami.Units.gridUnit * 14
        Layout.preferredWidth: Layout.minimumWidth
        Layout.minimumHeight: root.vertical ? Kirigami.Units.gridUnit * 2 : -1
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Search")
        Accessible.description: root.toolTipSubText
        onClicked: root.expanded = !root.expanded
        Keys.onReturnPressed: root.expanded = true
        Keys.onEnterPressed: root.expanded = true
        Keys.onSpacePressed: root.expanded = true
        readonly property bool lit: area.containsMouse || area.activeFocus || root.expanded

        // rust-glass motion: the bar sinks a little under the finger and springs back.
        scale: area.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }

        // The glow of the ChoutesOS purple around the bar while it is in use.
        Rectangle {
            anchors.fill: pill
            anchors.margins: -2
            radius: height / 2
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g,
                                  Kirigami.Theme.highlightColor.b, 0.22)
            opacity: area.lit ? 1 : 0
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
            property real lift: area.pressed ? 0.20 : area.lit ? 0.15 : 0.09
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, pill.lift + 0.05) }
                GradientStop { position: 1; color: Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, pill.lift - 0.03) }
            }
            border.width: 1
            border.color: area.lit
                ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.7)
                : Qt.rgba(pill.ink.r, pill.ink.g, pill.ink.b, 0.16)
            Behavior on border.color { ColorAnimation { duration: Kirigami.Units.longDuration } }
            Behavior on lift { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.vertical ? 0 : pill.height * 0.36
                anchors.rightMargin: root.vertical ? 0 : pill.height * 0.18
                spacing: Kirigami.Units.smallSpacing * 2

                // The search glass in the ChoutesOS purple; it turns a little when in use.
                Kirigami.Icon {
                    Layout.alignment: root.vertical ? Qt.AlignCenter : Qt.AlignVCenter
                    Layout.fillWidth: root.vertical
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: Kirigami.Units.iconSizes.small
                    source: "search"
                    isMask: true
                    color: Kirigami.Theme.highlightColor
                    rotation: area.lit ? -12 : 0
                    scale: area.lit ? 1.12 : 1
                    Behavior on rotation { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }
                    Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }
                }
                PlasmaComponents3.Label {
                    visible: !root.vertical
                    Layout.fillWidth: true
                    text: root.expanded && root.query !== "" ? root.query : i18n("Search apps and files")
                    font.weight: Font.Medium
                    font.letterSpacing: 0.2
                    opacity: area.lit ? 0.9 : 0.7
                    elide: Text.ElideRight
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
                }
            }
        }
    }

    // The search, right above the bar: results on top, the field at the bottom next to the bar.
    fullRepresentation: FocusScope {
        id: panel
        Layout.minimumWidth: Kirigami.Units.gridUnit * 26
        Layout.preferredWidth: Kirigami.Units.gridUnit * 30
        Layout.minimumHeight: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: Kirigami.Units.gridUnit * 28
        focus: true

        readonly property var results: runner.count > 0 ? runner.modelForRow(0) : null

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) {
                    field.text = "";
                    list.currentIndex = 0;
                    field.forceActiveFocus();
                }
            }
        }
        Component.onCompleted: field.forceActiveFocus()

        function openCurrent() {
            if (panel.results && list.currentIndex >= 0 && list.currentIndex < list.count) {
                panel.results.trigger(list.currentIndex, "", null);
                root.expanded = false;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing * 2

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                text: field.text === "" ? i18n("Search") : i18n("Best matches")
                font.weight: Font.DemiBold
                opacity: 0.85
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: panel.results
                currentIndex: 0
                keyNavigationWraps: true
                highlightMoveDuration: Kirigami.Units.shortDuration
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                QQC2.ScrollBar.vertical: PlasmaComponents3.ScrollBar {}

                section.property: "group"
                section.criteria: ViewSection.FullString
                section.delegate: PlasmaComponents3.Label {
                    required property string section
                    width: ListView.view.width
                    topPadding: Kirigami.Units.smallSpacing * 2
                    leftPadding: Kirigami.Units.smallSpacing
                    text: section
                    font: Kirigami.Theme.smallFont
                    opacity: 0.6
                }

                highlight: Rectangle {
                    radius: Kirigami.Units.cornerRadius * 2
                    color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g,
                                   Kirigami.Theme.highlightColor.b, 0.28)
                    border.width: 1
                    border.color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g,
                                          Kirigami.Theme.highlightColor.b, 0.6)
                }

                delegate: MouseArea {
                    id: row
                    required property int index
                    required property var model
                    width: ListView.view.width
                    height: Kirigami.Units.gridUnit * 2.6
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) list.currentIndex = index
                    onClicked: {
                        list.currentIndex = index;
                        panel.openCurrent();
                    }
                    // rust-glass motion: each result fades in.
                    opacity: 0
                    Component.onCompleted: opacity = 1
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                        anchors.rightMargin: Kirigami.Units.smallSpacing * 2
                        spacing: Kirigami.Units.smallSpacing * 3
                        Kirigami.Icon {
                            implicitWidth: Kirigami.Units.iconSizes.medium
                            implicitHeight: Kirigami.Units.iconSizes.medium
                            source: row.model.decoration
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PlasmaComponents3.Label {
                                Layout.fillWidth: true
                                text: row.model.display
                                elide: Text.ElideRight
                            }
                            PlasmaComponents3.Label {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: row.model.description || ""
                                font: Kirigami.Theme.smallFont
                                opacity: 0.6
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                PlasmaExtras.PlaceholderMessage {
                    anchors.centerIn: parent
                    width: parent.width - Kirigami.Units.gridUnit * 4
                    visible: list.count === 0
                    iconName: field.text === "" ? "search" : "edit-none"
                    text: field.text === "" ? i18n("Type to find apps, files and settings")
                                            : (runner.querying ? i18n("Searching…") : i18n("Nothing found"))
                }
            }

            // The field, at the bottom, next to the bar of the taskbar.
            PlasmaExtras.SearchField {
                id: field
                Layout.fillWidth: true
                focus: true
                placeholderText: i18n("Search apps and files")
                onTextChanged: {
                    root.query = text;
                    list.currentIndex = 0;
                }
                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onReturnPressed: panel.openCurrent()
                Keys.onEnterPressed: panel.openCurrent()
                Keys.onEscapePressed: root.expanded = false
            }
        }
    }
}
