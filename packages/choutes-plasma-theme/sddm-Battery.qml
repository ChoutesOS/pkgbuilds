/*
    Battery state for the ChoutesOS login screen (Plasma power management). The login screen
    leaves the battery button out on computers without a battery, and when this file cannot be
    loaded.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.kde.plasma.plasma5support as P5Support

Item {
    width: 0
    height: 0
    P5Support.DataSource {
        id: power
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter"]
    }
    readonly property var batteryData: power.data["Battery"] ? power.data["Battery"] : ({})
    readonly property bool present: batteryData["Has Battery"] === true || batteryData["Has Cumulative"] === true
    readonly property int percent: batteryData["Percent"] !== undefined ? Number(batteryData["Percent"]) : 100
    readonly property bool charging: power.data["AC Adapter"] ? power.data["AC Adapter"]["Plugged in"] === true : false
    readonly property string tip: percent + "%" + (charging ? " · " + qsTr("Plugged in") : "")
}
