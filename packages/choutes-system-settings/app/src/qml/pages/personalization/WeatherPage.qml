// SPDX-License-Identifier: GPL-3.0-or-later
// Personalization > Weather: the place and unit of the weather on the
// sign-in and lock screens and on every ChoutesOS weather widget, and
// whether the desktop shows the weather widget.
// Saving the screens' weather asks for the password once for a few minutes.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "Personalization"), target: "personalization" },
             { text: i18nc("@title settings page", "Weather") }]

    WeatherSettings { id: weather }
    DesktopWidgets { id: widgets }

    readonly property var w: weather.weather
    readonly property bool on: w.on !== false
    readonly property string unit: w.unit || "auto"
    readonly property bool picked: (w.latitude || "") !== ""

    function save(on, unit, lat, lon, name) { weather.save(on, unit, lat, lon, name) }
    function keepPlace(on, unit) {
        page.save(on, unit, page.picked ? page.w.latitude : "", page.picked ? page.w.longitude : "", page.picked ? page.w.name : "")
    }

    InfoBar {
        objectName: "weatherError"
        Layout.fillWidth: true
        open: weather.error !== ""
        severity: "error"
        title: i18nc("@title", "Not saved")
        message: weather.error === "cancelled" ? i18nc("@info", "The password wasn't entered. Try again.")
                                               : i18nc("@info", "The weather couldn't be saved. Try again.")
    }

    ToggleCard {
        searchId: "weather-on"
        Layout.fillWidth: true
        iconName: "weather-few-clouds"
        iconFallback: "weather-clear"
        title: i18nc("@title", "Weather on the sign-in and lock screens")
        enabled: !weather.saving
        checked: page.on
        onToggled: page.keepPlace(checked, page.unit)
    }

    ToggleCard {
        searchId: "weather-widget"
        Layout.fillWidth: true
        visible: widgets.weatherAvailable
        iconName: "weather-few-clouds"
        iconFallback: "weather-clear"
        title: i18nc("@title", "Weather widget on the desktop")
        checked: widgets.weather
        onToggled: widgets.weather = checked
    }

    ComboCard {
        searchId: "weather-unit"
        Layout.fillWidth: true
        iconName: "temperature-normal"
        iconFallback: "weather-few-clouds"
        title: i18nc("@title", "Temperature unit")
        enabled: !weather.saving
        textRole: "text"
        valueRole: "value"
        model: [{ value: "auto", text: i18nc("@item:inlistbox", "From my region") },
                { value: "celsius", text: i18nc("@item:inlistbox", "Celsius (°C)") },
                { value: "fahrenheit", text: i18nc("@item:inlistbox", "Fahrenheit (°F)") }]
        currentIndex: indexOfValue(page.unit)
        onActivated: (index) => page.keepPlace(page.on, model[index].value)
    }

    SectionHeader { text: i18nc("@title:group", "Place") }
    ButtonCard {
        objectName: "weatherPlace"
        searchId: "weather-place"
        Layout.fillWidth: true
        iconName: "mark-location"
        iconFallback: "find-location"
        title: page.picked ? page.w.name : (page.w.zoneCity || i18nc("@info", "Your time zone"))
        description: page.picked ? i18nc("@info", "Picked by you")
                                 : i18nc("@info", "The city of your time zone")
        enabled: page.picked && !weather.saving
        buttonText: i18nc("@action:button", "Use my time zone")
        onButtonClicked: page.save(page.on, page.unit, "", "", "")
    }

    TextField {
        id: searchField
        objectName: "weatherSearch"
        Layout.fillWidth: true
        placeholderText: i18nc("@info:placeholder", "Search for a city")
        onTextEdited: searchTimer.restart()
        Timer { id: searchTimer; interval: 500; onTriggered: weather.search(searchField.text) }
    }

    Text {
        Layout.fillWidth: true
        visible: weather.searchState !== ""
        font: Theme.body
        color: Theme.textSecondary
        wrapMode: Text.WordWrap
        text: weather.searchState === "searching" ? i18nc("@info", "Searching…")
            : weather.searchState === "none" ? i18nc("@info", "No place with that name. Try another spelling.")
            : i18nc("@info", "No connection. Connect to the internet and try again.")
    }

    Repeater {
        model: weather.places
        delegate: ButtonCard {
            required property var modelData
            Layout.fillWidth: true
            iconName: "mark-location"
            iconFallback: "find-location"
            title: modelData.name
            description: modelData.detail
            enabled: !weather.saving
            buttonText: i18nc("@action:button", "Use")
            onButtonClicked: {
                page.save(page.on, page.unit, modelData.latitude, modelData.longitude, modelData.name)
                searchField.text = ""
                weather.search("")
            }
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.topMargin: Theme.s4
        font: Theme.caption
        color: Theme.textSecondary
        wrapMode: Text.WordWrap
        text: i18nc("@info", "Weather from Open-Meteo. No account is needed.")
    }
}
