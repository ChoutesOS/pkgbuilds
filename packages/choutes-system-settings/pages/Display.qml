/*
    System > Display: brightness, night light, and for every screen its scale, resolution,
    refresh rate and orientation (kscreen-doctor, as KDE's own display settings use).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("Display")
    parentTitle: qsTr("System")
    parentPage: "system"

    property var screens: backend.get("display") || []
    property int brightness: backend.get("brightness") ?? -1
    property bool night: backend.get("nightlight") || false
    Connections {
        target: backend
        function onChanged(part) {
            if (part === "display") page.screens = backend.get("display") || [];
            else if (part === "brightness") page.brightness = backend.get("brightness") ?? -1;
            else if (part === "nightlight") page.night = backend.get("nightlight") || false;
        }
    }
    readonly property var scales: [100, 125, 150, 175, 200, 225, 250, 300]
    readonly property var rotations: [
        { v: "none", n: 1, t: qsTr("Landscape") }, { v: "left", n: 2, t: qsTr("Portrait") },
        { v: "inverted", n: 4, t: qsTr("Landscape (flipped)") }, { v: "right", n: 8, t: qsTr("Portrait (flipped)") }]

    SettingsSection { text: qsTr("Brightness & colour") }
    SettingsRow {
        visible: page.brightness >= 0
        glyph: "sun"
        title: qsTr("Brightness")
        subtitle: qsTr("Built-in screen")
        SettingsSlider {
            width: 260
            from: 1; to: 100
            value: page.brightness
            onReleased: (v) => backend.setBrightness(Math.round(v))
        }
    }
    SettingsRow {
        glyph: "moon"
        title: qsTr("Night light")
        subtitle: qsTr("Warmer colours in the evening, easier on the eyes")
        Text { text: page.night ? qsTr("On") : qsTr("Off"); color: theme.c.textMuted; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
        SettingsSwitch {
            checked: page.night
            anchors.verticalCenter: parent.verticalCenter
            onToggled: (v) => { page.night = v; backend.setNightLight(v) }
        }
    }
    SettingsLink { glyph: "clock"; title: qsTr("Night light schedule"); subtitle: qsTr("When it turns on, and how warm"); kcm: "kcm_nightlight" }

    Repeater {
        model: page.screens
        delegate: Column {
            id: screen
            required property var modelData
            width: parent.width
            spacing: 4
            SettingsSection {
                text: page.screens.length > 1 ? qsTr("Scale & layout: %1").arg(screen.modelData.label) : qsTr("Scale & layout")
            }
            SettingsRow {
                glyph: "scale"
                title: qsTr("Scale")
                subtitle: qsTr("The size of text, apps and other items")
                SettingsDropdown {
                    model: page.scales.map(s => s + "%" + (s === 100 ? " " + qsTr("(Recommended)") : ""))
                    currentIndex: page.scales.indexOf(screen.modelData.scale)
                    emptyText: screen.modelData.scale + "%"
                    onActivated: (i) => backend.setDisplay(screen.modelData.name, "scale", String(page.scales[i]))
                }
            }
            SettingsRow {
                glyph: "monitor"
                title: qsTr("Display resolution")
                subtitle: qsTr("Fit the picture to the connected screen")
                SettingsDropdown {
                    model: screen.modelData.sizes.map(s => s.replace(" x ", " \u00d7 ") + (s === screen.modelData.preferred ? " " + qsTr("(Recommended)") : ""))
                    currentIndex: screen.modelData.sizes.indexOf(screen.modelData.size)
                    onActivated: (i) => backend.setDisplay(screen.modelData.name, "size", screen.modelData.sizes[i])
                }
            }
            SettingsRow {
                glyph: "bolt"
                title: qsTr("Refresh rate")
                subtitle: qsTr("A higher rate gives smoother motion, for games too")
                visible: screen.modelData.rates.length > 0
                SettingsDropdown {
                    model: screen.modelData.rates.map(r => r + " Hz")
                    currentIndex: screen.modelData.rates.indexOf(screen.modelData.rate)
                    onActivated: (i) => backend.setDisplay(screen.modelData.name, "rate", String(screen.modelData.rates[i]))
                }
            }
            SettingsRow {
                glyph: "rotate"
                title: qsTr("Display orientation")
                SettingsDropdown {
                    model: page.rotations.map(r => r.t)
                    currentIndex: page.rotations.findIndex(r => r.n === screen.modelData.rotation)
                    onActivated: (i) => backend.setDisplay(screen.modelData.name, "rotation", page.rotations[i].v)
                }
            }
        }
    }
    SettingsSection { text: qsTr("Related settings") }
    SettingsLink { glyph: "layers"; title: qsTr("Advanced display settings"); subtitle: qsTr("Arrange screens, mirror, HDR, adaptive sync"); kcm: "kcm_kscreen" }
}
