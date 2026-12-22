// SPDX-FileCopyrightText: 2026 Choutes Project
// SPDX-License-Identifier: LGPL-2.1-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore

import org.kde.kirigami as Kirigami

import org.kde.plasmasetup.components as PlasmaSetupComponents

/**
 * ChoutesOS: the look of the new account, dark or light, an accent colour, and the cursor
 * (Choutes or Choutes Light; folders Choutes-Cursors and Choutes-Cursors-Light). The choice is kept in /var/lib/choutes/setup/appearance.conf, shown
 * at once in this setup session (choutes-setup-preview.path), and applied to the new account before
 * its first desktop starts (/usr/lib/choutes/first-appearance); the cursor at its first login
 * (/usr/lib/choutes/setup-user). The folders follow the accent colour. All can be changed later in
 * System Settings (Colours & Themes).
 */
PlasmaSetupComponents.SetupModule {
    id: root

    nextEnabled: true

    property string scheme: "dark"
    property string accent: "#9660F8"
    property string cursor: "Choutes-Cursors"
    readonly property color accentColor: root.accent
    readonly property color ink: Kirigami.Theme.textColor
    readonly property var accents: [
        { name: i18n("Purple"), color: "#9660F8" },
        { name: i18n("Blue"), color: "#3D8BFD" },
        { name: i18n("Teal"), color: "#14B8A6" },
        { name: i18n("Green"), color: "#22C55E" },
        { name: i18n("Amber"), color: "#F5A524" },
        { name: i18n("Orange"), color: "#F97316" },
        { name: i18n("Red"), color: "#EF4444" },
        { name: i18n("Pink"), color: "#EC4899" }
    ]

    Settings {
        id: saved
        location: "file:///var/lib/choutes/setup/appearance.conf"
        property string scheme: "dark"
        property string accent: "#9660F8"
        property string cursor: "Choutes-Cursors"
    }
    Component.onCompleted: {
        root.scheme = saved.scheme === "light" ? "light" : "dark";
        root.accent = /^#[0-9A-Fa-f]{6}$/.test(saved.accent) ? saved.accent : "#9660F8";
        root.cursor = saved.cursor === "Choutes-Cursors-Light" ? "Choutes-Cursors-Light" : "Choutes-Cursors";
    }
    // Written to the disk at once: the setup session shows the choice right away
    // (choutes-setup-preview), and the new account gets it at its first login.
    onSchemeChanged: { saved.scheme = root.scheme; saved.sync(); }
    onAccentChanged: { saved.accent = root.accent; saved.sync(); }
    onCursorChanged: { saved.cursor = root.cursor; saved.sync(); }

    // Inline components do not see the ids of this file: the state is passed in.
    component ThemeCard: Rectangle {
        id: card
        property string key
        property string title
        property url preview
        property string current
        property color accentColor
        property color ink
        // Height of the picture against its width (16:9 for the looks, wider for the cursors).
        property real ratio: 0.5625
        signal picked(string key)
        readonly property bool chosen: card.current === card.key
        Layout.fillWidth: true
        Layout.preferredHeight: width * card.ratio + 20 + 52
        radius: Kirigami.Units.cornerRadius * 2
        color: chosen ? Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.16) : Qt.rgba(ink.r, ink.g, ink.b, 0.05)
        border.width: chosen ? 2 : 1
        border.color: chosen ? accentColor : Qt.rgba(ink.r, ink.g, ink.b, 0.15)
        Behavior on color { ColorAnimation { duration: 150 } }

        // The preview of the look in the new design of ChoutesOS.
        Rectangle {
            id: shotFrame
            x: 10
            y: 10
            width: parent.width - 20
            height: width * card.ratio
            radius: Kirigami.Units.cornerRadius * 1.5
            clip: true
            color: "#0B0816"
            Image {
                id: shot
                anchors.fill: parent
                source: card.preview
                fillMode: Image.PreserveAspectCrop
                smooth: true
                mipmap: true
                sourceSize.width: 960
            }
        }
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 14
            Label {
                Layout.fillWidth: true
                text: card.title
                font.weight: Font.DemiBold
            }
            Rectangle {
                width: 20
                height: 20
                radius: 10
                color: "transparent"
                border.width: 2
                border.color: card.chosen ? card.accentColor : Qt.rgba(card.ink.r, card.ink.g, card.ink.b, 0.35)
                Rectangle {
                    anchors.centerIn: parent
                    width: 10
                    height: 10
                    radius: 5
                    color: card.accentColor
                    visible: card.chosen
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: card.picked(card.key)
        }
    }

    contentItem: ScrollView {
        id: scroll
        clip: true

        ColumnLayout {
            width: Math.min(scroll.availableWidth, Kirigami.Units.gridUnit * 34)
            x: (scroll.availableWidth - width) / 2
            spacing: Kirigami.Units.largeSpacing * 2

            Label {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: i18n("Pick a look, a colour, and a cursor. You can change them any time in System Settings.")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing * 2
                ThemeCard {
                    key: "dark"
                    current: root.scheme
                    accentColor: root.accentColor
                    ink: root.ink
                    onPicked: (key) => root.scheme = key
                    title: i18n("Dark")
                    preview: "file:///usr/share/choutes/setup/preview-dark.png"
                }
                ThemeCard {
                    key: "light"
                    current: root.scheme
                    accentColor: root.accentColor
                    ink: root.ink
                    onPicked: (key) => root.scheme = key
                    title: i18n("Light")
                    preview: "file:///usr/share/choutes/setup/preview-light.png"
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                horizontalAlignment: Text.AlignHCenter
                text: i18n("Accent colour")
                font.weight: Font.DemiBold
            }

            Flow {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(parent.width, root.accents.length * 56)
                spacing: 12
                Repeater {
                    model: root.accents
                    delegate: Item {
                        id: swatch
                        required property var modelData
                        readonly property bool chosen: root.accent.toUpperCase() === modelData.color.toUpperCase()
                        width: 44
                        height: 44
                        Rectangle {
                            anchors.centerIn: parent
                            width: swatch.chosen ? 44 : 34
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: swatch.chosen ? 3 : 0
                            border.color: swatch.modelData.color
                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: 32
                            height: 32
                            radius: 16
                            color: swatch.modelData.color
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 18
                                height: 18
                                visible: swatch.chosen
                                source: "checkmark"
                                color: "white"
                                isMask: true
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked: root.accent = swatch.modelData.color
                            ToolTip.visible: containsMouse
                            ToolTip.text: swatch.modelData.name
                        }
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                horizontalAlignment: Text.AlignHCenter
                text: i18n("Cursor")
                font.weight: Font.DemiBold
            }

            // The ChoutesOS cursors: dark with a white outline, or light with a dark outline.
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing * 2
                ThemeCard {
                    key: "Choutes-Cursors"
                    ratio: 0.46875
                    current: root.cursor
                    accentColor: root.accentColor
                    ink: root.ink
                    onPicked: (key) => root.cursor = key
                    title: i18n("Choutes")
                    preview: "file:///usr/share/choutes/setup/cursor-dark.png"
                }
                ThemeCard {
                    key: "Choutes-Cursors-Light"
                    ratio: 0.46875
                    current: root.cursor
                    accentColor: root.accentColor
                    ink: root.ink
                    onPicked: (key) => root.cursor = key
                    title: i18n("Choutes Light")
                    preview: "file:///usr/share/choutes/setup/cursor-light.png"
                }
            }

            // Back to the look of ChoutesOS: dark, purple, the Choutes cursor.
            Button {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Kirigami.Units.largeSpacing
                icon.name: "edit-reset"
                text: i18n("Reset to the ChoutesOS look")
                enabled: root.scheme !== "dark" || root.accent.toUpperCase() !== root.accents[0].color.toUpperCase()
                         || root.cursor !== "Choutes-Cursors"
                onClicked: {
                    root.scheme = "dark";
                    root.accent = root.accents[0].color;
                    root.cursor = "Choutes-Cursors";
                }
            }
        }
    }
}
