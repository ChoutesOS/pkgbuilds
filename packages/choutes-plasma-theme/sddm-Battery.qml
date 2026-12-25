/*
    Battery state for the ChoutesOS login and lock screens, from the battery module of the
    desktop (the same one the battery of the taskbar uses, so both always agree). The bolt shows
    only while the battery really charges; "Plugged in" only while the charger is in. The screens
    leave the battery button out on computers without a battery, and when this file cannot be
    loaded.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.kde.plasma.private.battery

Item {
    width: 0
    height: 0
    BatteryControlModel {
        id: power
    }
    readonly property bool present: power.hasInternalBatteries
    readonly property int percent: Math.round(power.percent)
    readonly property bool pluggedIn: power.pluggedIn
    readonly property bool charging: pluggedIn && power.state === BatteryControlModel.Charging
    readonly property string tip: percent + "%"
        + (charging ? " · " + qsTr("Charging") : pluggedIn ? " · " + qsTr("Plugged in") : "")
}
