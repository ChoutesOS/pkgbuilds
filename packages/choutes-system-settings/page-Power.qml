/*
    System > Power: the battery, the power mode (power-profiles-daemon) and screen and sleep.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("Power")
    parentTitle: qsTr("System")
    parentPage: "system"

    property var power: backend.get("power") || ({ profiles: [], battery: {} })
    Connections {
        target: backend
        function onChanged(part) { if (part === "power") page.power = backend.get("power") || ({ profiles: [], battery: {} }) }
    }
    readonly property bool hasBattery: !!page.power.battery && page.power.battery.percent !== undefined
    readonly property var care: page.power.care || ({ mode: "", on: false, level: 20 })
    property int dragLevel: -1
    readonly property int level: dragLevel >= 0 ? dragLevel : (care.level || 20)
    property string said: ""
    Connections {
        target: backend
        function onChanged(part) { if (part === "powerSaid") page.said = backend.get("powerSaid") || "" }
    }
    readonly property var names: ({ "performance": qsTr("Best performance"), "balanced": qsTr("Balanced"), "power-saver": qsTr("Power saver") })

    SettingsRow {
        visible: page.power.battery && page.power.battery.percent !== undefined
        glyph: "battery"
        title: qsTr("Battery")
        subtitle: page.power.battery && page.power.battery.status === "Charging" ? qsTr("Charging") : page.power.battery && page.power.battery.status === "Full" ? qsTr("Full") : qsTr("On battery")
        Text { text: (page.power.battery ? page.power.battery.percent : 0) + "%"; color: theme.c.text; font.pixelSize: 18; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
    }
    SettingsRow {
        glyph: "bolt"
        title: qsTr("Power mode")
        subtitle: page.power.profiles.length ? qsTr("More speed for games, or longer battery life") : qsTr("Power modes are not available on this computer")
        dim: page.power.profiles.length === 0
        SettingsDropdown {
            visible: page.power.profiles.length > 0
            model: page.power.profiles.map(p => page.names[p] || p)
            currentIndex: page.power.profiles.indexOf(page.power.profile)
            onActivated: (i) => backend.setPowerProfile(page.power.profiles[i])
        }
    }
    SettingsSection { text: qsTr("Battery care"); visible: page.hasBattery }
    SettingsRow {
        visible: page.hasBattery
        glyph: "plug"
        title: page.care.mode === "force-discharge" ? qsTr("Run on the battery when it is full")
                                                     : qsTr("Pause charging when the battery is full")
        subtitle: page.care.mode === "force-discharge"
                  ? qsTr("At 100% the laptop stops using the charger and runs on the battery, then charges again at %1%").arg(page.level)
                  : page.care.mode !== ""
                  ? qsTr("At 100% charging stops and starts again at %1%. This laptop keeps running on the charger meanwhile").arg(page.level)
                  : qsTr("This laptop's battery does not let ChoutesOS control charging")
        dim: page.care.mode === ""
        SettingsSwitch {
            visible: page.care.mode !== ""
            anchors.verticalCenter: parent.verticalCenter
            checked: page.care.on === true
            onToggled: value => backend.setBatteryCare(value, page.level)
        }
    }
    SettingsRow {
        visible: page.hasBattery && page.care.mode !== "" && page.care.on === true
        indent: 34
        title: qsTr("Charge again at")
        subtitle: qsTr("The battery level where charging starts again")
        SettingsSlider {
            width: 220
            anchors.verticalCenter: parent.verticalCenter
            from: 5; to: 95
            value: page.level
            onMoved: v => page.dragLevel = Math.round(v)
            onReleased: v => { page.dragLevel = -1; backend.setBatteryCare(true, Math.round(v)) }
        }
    }
    Text {
        visible: page.said !== ""
        width: parent.width
        text: page.said
        color: theme.c.textMuted
        font.pixelSize: 13
        wrapMode: Text.WordWrap
    }
    SettingsSection { text: qsTr("Screen and sleep") }
    SettingsLink { glyph: "moon"; title: qsTr("Screen and sleep"); subtitle: qsTr("When the screen turns off and the computer sleeps, lid and power button"); kcm: "kcm_powerdevilprofilesconfig" }
    SettingsLink { glyph: "power"; title: qsTr("Session"); subtitle: qsTr("What happens at sign-in and shut down"); kcm: "kcm_smserver" }
}
