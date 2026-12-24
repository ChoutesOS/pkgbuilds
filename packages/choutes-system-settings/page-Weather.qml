/*
    Personalization > Weather: one place and unit for the weather on the desktop widget and on
    the login and lock screens, and the weather of those screens on or off. Nothing to set on the
    widget itself.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls
import ".."

SettingsPage {
    id: page
    title: qsTr("Weather")
    parentTitle: qsTr("Personalization")
    parentPage: "personalization"

    property var w: backend.get("weather") || ({ on: true, unit: "auto", name: "", latitude: "", longitude: "", zoneCity: "" })
    property var places: backend.get("places") || []
    property bool searching: false
    property string said: ""
    Connections {
        target: backend
        function onChanged(part) {
            if (part === "weather") page.w = backend.get("weather") || page.w
            else if (part === "weatherSaid") page.said = backend.get("weatherSaid") || ""
            else if (part === "places") { page.places = backend.get("places") || []; page.searching = false
                                           page.failed = backend.get("places") === null }
        }
    }
    property bool failed: false
    property bool triedSearch: false
    readonly property bool picked: page.w.latitude !== "" && page.w.longitude !== ""
    readonly property var units: ["auto", "celsius", "fahrenheit"]
    function save(on, unit, lat, lon, name) { backend.setWeather(on, unit, lat, lon, name) }

    SettingsRow {
        glyph: "pin"
        title: page.picked ? page.w.name : qsTr("Automatic")
        subtitle: page.picked ? qsTr("The place of the weather on the desktop, the login and the lock screen")
                              : page.w.zoneCity !== "" ? qsTr("The city of your time zone: %1").arg(page.w.zoneCity)
                              : qsTr("The city of your time zone")
        SettingsButton {
            visible: page.picked
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Use automatic")
            onClicked: page.save(page.w.on, page.w.unit, "", "", "")
        }
    }
    SettingsSection { text: qsTr("Change the place") }
    Rectangle {
        width: parent.width
        height: 58
        radius: 6
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        Row {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Rectangle {
                width: Math.min(360, page.width - 180); height: 34; radius: 6
                color: theme.c.surfaceAlt
                border.width: field.activeFocus ? 2 : 1
                border.color: field.activeFocus ? theme.c.accent : theme.c.border
                SettingsGlyph { name: "search"; size: 15; color: theme.c.textMuted; x: 10; anchors.verticalCenter: parent.verticalCenter }
                Controls.TextField {
                    id: field
                    anchors.fill: parent
                    anchors.leftMargin: 32
                    anchors.rightMargin: 10
                    placeholderText: qsTr("City or town, for example Kuala Lumpur")
                    placeholderTextColor: theme.c.textFaint
                    color: theme.c.text
                    font.pixelSize: 13
                    background: Item { }
                    onAccepted: find.clicked()
                }
            }
            SettingsButton {
                id: find
                primary: true
                text: qsTr("Search")
                enabled: field.text.trim().length >= 2
                onClicked: { page.searching = true; page.failed = false; page.triedSearch = true; backend.searchPlaces(field.text) }
            }
        }
    }
    Text {
        visible: page.searching || page.failed || (field.text !== "" && !page.searching && page.places.length === 0 && page.triedSearch)
        width: parent.width
        text: page.searching ? qsTr("Searching...") : page.failed ? qsTr("No internet connection. Try again when you are online.")
                             : qsTr("No place with that name.")
        color: theme.c.textMuted
        font.pixelSize: 13
        wrapMode: Text.WordWrap
    }
    Repeater {
        model: page.places
        delegate: SettingsRow {
            required property var modelData
            glyph: "pin"
            title: modelData.name
            subtitle: modelData.detail
            clickable: true
            onClicked: { page.save(page.w.on, page.w.unit, modelData.latitude, modelData.longitude, modelData.name)
                         page.places = []; field.text = "" }
        }
    }
    SettingsSection { text: qsTr("Show") }
    SettingsRow {
        glyph: "thermometer"
        title: qsTr("Temperature unit")
        subtitle: qsTr("Automatic follows the region of this computer")
        SettingsDropdown {
            model: [qsTr("Automatic"), qsTr("Celsius (°C)"), qsTr("Fahrenheit (°F)")]
            currentIndex: Math.max(0, page.units.indexOf(page.w.unit))
            onActivated: (i) => page.save(page.w.on, page.units[i], page.w.latitude, page.w.longitude, page.w.name)
        }
    }
    SettingsRow {
        glyph: "lock"
        title: qsTr("Weather on the login and lock screens")
        subtitle: qsTr("The temperature and the sky now, under the clock")
        SettingsSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: page.w.on
            onToggled: value => page.save(value, page.w.unit, page.w.latitude, page.w.longitude, page.w.name)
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
    Text {
        width: parent.width
        text: qsTr("The login and lock screens are the same for everyone on this computer, so the administrator password is asked once. Weather data: Open-Meteo.")
        color: theme.c.textFaint
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }
}
