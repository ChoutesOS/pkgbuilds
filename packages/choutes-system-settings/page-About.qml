/*
    System > About: this computer and ChoutesOS (what Info Center showed first), to read or copy.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("About")
    parentTitle: qsTr("System")
    parentPage: "system"

    property var about: backend.get("about") || ({})
    property var storage: backend.get("storage") || ({})
    Connections {
        target: backend
        function onChanged(part) { if (part === "storage") page.storage = backend.get("storage") || ({}) }
    }
    property bool copied: false
    Timer { id: copiedTimer; interval: 2000; onTriggered: page.copied = false }
    function gb(bytes) { return Math.round((bytes || 0) / 1073741824) + " GB" }
    readonly property var device: [
        [qsTr("Device name"), settings.user.host || ""],
        [qsTr("Model"), page.about.device || ""],
        [qsTr("Processor"), page.about.cpu || ""],
        [qsTr("Graphics"), page.about.gpu || ""],
        [qsTr("Memory"), page.about.memory || ""],
        [qsTr("Storage"), page.storage.total ? qsTr("%1 (%2 free)").arg(page.gb(page.storage.total)).arg(page.gb(page.storage.free)) : ""]
    ].filter(r => r[1] !== "")
    readonly property var system: [
        [qsTr("Edition"), page.about.name || "ChoutesOS"],
        [qsTr("Version"), page.about.version || ""],
        [qsTr("Kernel"), page.about.kernel || ""],
        [qsTr("Desktop"), page.about.plasma ? "KDE Plasma " + page.about.plasma : ""]
    ].filter(r => r[1] !== "")
    function asText() {
        return device.concat(system).map(r => r[0] + ": " + r[1]).join("\n");
    }

    // The computer, with its name, as Raye Settings shows it.
    Rectangle {
        width: parent.width
        height: 96
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        Row {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16
            Rectangle {
                width: 60; height: 60; radius: 12
                color: theme.c.accentSoft
                border.width: 1; border.color: theme.c.accentSoftBorder
                SettingsGlyph { anchors.centerIn: parent; name: "monitor"; size: 30; color: theme.c.accentText }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text { text: settings.user.host || ""; color: theme.c.text; font.pixelSize: 20; font.weight: Font.DemiBold }
                Text { text: page.about.device || ""; color: theme.c.textMuted; font.pixelSize: 13 }
            }
        }
        SettingsButton {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            glyph: page.copied ? "check" : ""
            text: page.copied ? qsTr("Copied") : qsTr("Copy")
            onClicked: { backend.copyText(page.asText()); page.copied = true; copiedTimer.restart() }
        }
    }

    component Specs: Column {
        id: specs
        property string heading
        property string glyphName
        property var rows: []
        width: parent.width
        spacing: 4
        SettingsSection { text: specs.heading }
        Rectangle {
            width: parent.width
            height: list.height + 24
            radius: 6
            color: theme.c.surface
            border.width: 1; border.color: theme.c.border
            SettingsGlyph { x: 18; y: 16; name: specs.glyphName; size: 18; color: theme.c.textMuted }
            Column {
                id: list
                x: 52; y: 12
                width: parent.width - 70
                spacing: 8
                Repeater {
                    model: specs.rows
                    delegate: Row {
                        required property var modelData
                        width: list.width
                        Text { width: 170; text: modelData[0]; color: theme.c.textMuted; font.pixelSize: 13 }
                        Text { width: parent.width - 170; text: modelData[1]; color: theme.c.text; font.pixelSize: 13; wrapMode: Text.WordWrap }
                    }
                }
            }
        }
    }
    Specs { heading: qsTr("Device specifications"); glyphName: "chip"; rows: page.device }
    Specs { heading: qsTr("ChoutesOS specifications"); glyphName: "info"; rows: page.system }

    SettingsSection { text: qsTr("Related settings") }
    SettingsLink { glyph: "cpu"; title: qsTr("Hardware details"); subtitle: qsTr("Every device of this computer, in detail"); kcm: "kcm_pci" }
    SettingsLink { glyph: "drive"; title: qsTr("Storage"); subtitle: qsTr("Free up space with Cleaner"); app: "cleaner" }
    SettingsLink { glyph: "chip"; title: qsTr("Drivers"); subtitle: qsTr("Graphics drivers and firmware in Driver Manager"); app: "drivers" }
}
