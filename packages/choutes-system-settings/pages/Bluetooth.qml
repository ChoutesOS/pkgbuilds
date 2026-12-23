/*
    Bluetooth & devices: Bluetooth on or off, the paired devices (connect, disconnect), adding
    a device, and the settings of mouse, keyboard, controllers and printers.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("Bluetooth & devices")

    property var bt: backend.get("bluetooth") || ({ present: true, powered: false, devices: [] })
    Connections {
        target: backend
        function onChanged(part) { if (part === "bluetooth") page.bt = backend.get("bluetooth") || ({ present: false, powered: false, devices: [] }) }
    }
    function glyphOf(kind) {
        if (kind.indexOf("audio") >= 0 || kind.indexOf("headset") >= 0 || kind.indexOf("headphone") >= 0) return "audio";
        if (kind.indexOf("gaming") >= 0 || kind.indexOf("joystick") >= 0) return "gamepad";
        if (kind.indexOf("mouse") >= 0) return "mouse";
        if (kind.indexOf("keyboard") >= 0) return "keyboard";
        if (kind.indexOf("phone") >= 0) return "tablet";
        return "bluetooth";
    }

    SettingsRow {
        glyph: "bluetooth"
        title: qsTr("Bluetooth")
        subtitle: !page.bt.present ? qsTr("No Bluetooth adapter found") : page.bt.powered ? qsTr("Discoverable as \u201c%1\u201d").arg(settings.user.host || "") : qsTr("Off")
        dim: !page.bt.present
        Text { visible: page.bt.present; text: page.bt.powered ? qsTr("On") : qsTr("Off"); color: theme.c.textMuted; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
        SettingsSwitch {
            visible: page.bt.present
            checked: page.bt.powered
            anchors.verticalCenter: parent.verticalCenter
            onToggled: (v) => backend.setBluetooth(v)
        }
    }
    SettingsSection { visible: page.bt.powered && page.bt.devices.length > 0; text: qsTr("Your devices") }
    Repeater {
        model: page.bt.powered ? page.bt.devices : []
        delegate: SettingsRow {
            id: dev
            required property var modelData
            glyph: page.glyphOf(modelData.kind || "")
            title: modelData.label
            subtitle: modelData.connected ? qsTr("Connected") : qsTr("Paired")
            SettingsButton {
                text: dev.modelData.connected ? qsTr("Disconnect") : qsTr("Connect")
                primary: !dev.modelData.connected
                onClicked: backend.connectDevice(dev.modelData.address, !dev.modelData.connected)
            }
        }
    }
    Related { section: "bluetooth"; heading: qsTr("Devices") }
}
