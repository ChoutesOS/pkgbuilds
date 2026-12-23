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
    SettingsSection { text: qsTr("Screen and sleep") }
    SettingsLink { glyph: "moon"; title: qsTr("Screen and sleep"); subtitle: qsTr("When the screen turns off and the computer sleeps, lid and power button"); kcm: "kcm_powerdevilprofilesconfig" }
    SettingsLink { glyph: "power"; title: qsTr("Session"); subtitle: qsTr("What happens at sign-in and shut down"); kcm: "kcm_smserver" }
}
