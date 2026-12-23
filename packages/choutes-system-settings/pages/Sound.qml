/*
    System > Sound: where sound plays and which microphone is used, their volume and mute
    (pactl, PipeWire).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("Sound")
    parentTitle: qsTr("System")
    parentPage: "system"

    property var sound: backend.get("sound") || ({ outputs: [], inputs: [] })
    Connections {
        target: backend
        function onChanged(part) { if (part === "sound") page.sound = backend.get("sound") || ({ outputs: [], inputs: [] }) }
    }

    component DeviceGroup: Column {
        id: group
        property string heading
        property string kind          // sink or source
        property string glyphName
        property var devices: []
        readonly property var current: devices.find(d => d.default) || devices[0]
        width: parent.width
        spacing: 4
        SettingsSection { text: group.heading }
        Text {
            visible: group.devices.length === 0
            text: qsTr("No device found.")
            color: theme.c.textMuted; font.pixelSize: 13
        }
        Repeater {
            model: group.devices
            delegate: SettingsRow {
                id: device
                required property var modelData
                glyph: group.glyphName
                title: modelData.label
                clickable: !modelData.default
                onClicked: backend.setDefaultDevice(group.kind, modelData.name)
                Rectangle {
                    width: 18; height: 18; radius: 9
                    anchors.verticalCenter: parent.verticalCenter
                    color: "transparent"
                    border.width: device.modelData.default ? 5 : 1.5
                    border.color: device.modelData.default ? theme.c.accent : theme.c.checkBorder
                    Behavior on border.width { NumberAnimation { duration: 160; easing.type: Easing.OutQuint } }
                }
            }
        }
        SettingsRow {
            visible: group.current !== undefined
            glyph: group.current && group.current.mute ? "close" : "audio"
            title: qsTr("Volume")
            SettingsSlider {
                width: 260
                from: 0; to: 100
                value: group.current ? group.current.volume : 0
                onReleased: (v) => backend.setVolume(group.kind, group.current.name, Math.round(v))
            }
            SettingsButton {
                text: group.current && group.current.mute ? qsTr("Unmute") : qsTr("Mute")
                onClicked: backend.setMute(group.kind, group.current.name, !group.current.mute)
            }
        }
    }

    DeviceGroup { heading: qsTr("Output"); kind: "sink"; glyphName: "audio"; devices: page.sound.outputs }
    DeviceGroup { heading: qsTr("Input"); kind: "source"; glyphName: "mic"; devices: page.sound.inputs }
    SettingsSection { text: qsTr("Advanced") }
    SettingsLink { glyph: "layers"; title: qsTr("More sound settings"); subtitle: qsTr("Every device, profiles, sound of each app"); kcm: "kcm_pulseaudio" }
    SettingsLink { glyph: "bell"; title: qsTr("System sounds"); subtitle: qsTr("Sounds the system plays"); kcm: "kcm_soundtheme" }
}
