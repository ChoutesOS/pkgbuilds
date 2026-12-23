/*
    ChoutesOS clock and weather: the time, the date and the weather where you are, on the
    rust-glass background of the ChoutesOS Plasma style. Weather from Open-Meteo
    (open-meteo.com, no account): only the city name and its coordinates are sent.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property date now: new Date()
    property string city: Plasmoid.configuration.city.trim() !== "" ? Plasmoid.configuration.city.trim()
                          : (timeSource.data.Local ? String(timeSource.data.Local["Timezone City"] || "").replace(/_/g, " ") : "")
    property string place: ""
    property var current: null
    property var days: []
    property bool failed: false
    // Each load gets a number; an answer that comes back after a newer load is dropped, so a
    // changed city never shows the weather of the place before it.
    property int loadNumber: 0
    // Fahrenheit only where it is used: many computers outside the US have the en_US locale.
    readonly property bool fahrenheit: Plasmoid.configuration.unit === 2
        || (Plasmoid.configuration.unit === 0 && Qt.locale().measurementSystem === Locale.ImperialUSSystem
            && timeSource.data.Local !== undefined && String(timeSource.data.Local["Timezone"] || "").startsWith("America/"))

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    toolTipMainText: Qt.formatTime(now, Qt.locale().timeFormat(Locale.ShortFormat))
    toolTipSubText: now.toLocaleDateString(Qt.locale(), Locale.LongFormat)

    P5Support.DataSource {
        id: timeSource
        engine: "time"
        connectedSources: ["Local"]
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Timer {
        id: refresh
        interval: root.failed ? 5 * 60 * 1000 : 30 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.load()
    }

    readonly property string latitude: Plasmoid.configuration.latitude
    readonly property string longitude: Plasmoid.configuration.longitude

    onCityChanged: load()
    onLatitudeChanged: load()
    onLongitudeChanged: load()
    onFahrenheitChanged: load()
    Component.onCompleted: load()

    function get(url, done) {
        const request = new XMLHttpRequest();
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            if (request.status !== 200) {
                console.warn("ChoutesOS weather:", request.status, url);
                root.failed = true;
                return;
            }
            try {
                done(JSON.parse(request.responseText));
            } catch (error) {
                console.warn("ChoutesOS weather:", error);
                root.failed = true;
            }
        };
        request.open("GET", url);
        request.send();
    }

    function load() {
        const number = ++root.loadNumber;
        if (city === "")
            return;
        console.log("ChoutesOS weather: city", city);
        if (latitude !== "" && longitude !== "") {
            forecast({ name: city, latitude: latitude, longitude: longitude }, number);
            return;
        }
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&format=json&name=" + encodeURIComponent(city),
            function (found) {
                if (number !== root.loadNumber)
                    return;
                if (!found.results || found.results.length === 0) {
                    console.warn("ChoutesOS weather: no place called", city);
                    root.failed = true;
                    return;
                }
                forecast(found.results[0], number);
            });
    }

    function forecast(at, number) {
        get("https://api.open-meteo.com/v1/forecast?latitude=" + at.latitude + "&longitude=" + at.longitude
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=4&timezone=auto"
            + (root.fahrenheit ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : ""),
            function (weather) {
                if (number !== root.loadNumber)
                    return;
                root.place = at.name;
                root.current = weather.current;
                const list = [];
                for (let i = 1; i < weather.daily.time.length; i++)
                    list.push({ day: weather.daily.time[i], code: weather.daily.weather_code[i],
                                high: weather.daily.temperature_2m_max[i], low: weather.daily.temperature_2m_min[i] });
                root.days = list;
                root.failed = false;
            });
    }

    // WMO weather codes: icon of the icon theme and words.
    function icon(code, day) {
        const n = day ? "" : "-night";
        if (code === 0) return "weather-clear" + n;
        if (code === 1) return "weather-few-clouds" + n;
        if (code === 2) return "weather-clouds" + n;
        if (code === 3) return "weather-overcast";
        if (code === 45 || code === 48) return "weather-fog";
        if (code >= 51 && code <= 57) return "weather-showers-scattered" + n;
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return "weather-showers" + n;
        if (code >= 71 && code <= 77) return "weather-snow" + n;
        if (code === 85 || code === 86) return "weather-snow-scattered" + n;
        if (code >= 95) return "weather-storm" + n;
        return "weather-none-available";
    }

    function words(code) {
        if (code === 0) return i18n("Clear");
        if (code === 1) return i18n("Mostly clear");
        if (code === 2) return i18n("Partly cloudy");
        if (code === 3) return i18n("Cloudy");
        if (code === 45 || code === 48) return i18n("Fog");
        if (code >= 51 && code <= 57) return i18n("Drizzle");
        if (code >= 61 && code <= 67) return i18n("Rain");
        if (code >= 71 && code <= 77) return i18n("Snow");
        if (code >= 80 && code <= 82) return i18n("Showers");
        if (code === 85 || code === 86) return i18n("Snow showers");
        if (code >= 95) return i18n("Thunderstorm");
        return "";
    }

    function degrees(value) {
        return Math.round(value) + "°";
    }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        Layout.minimumHeight: Kirigami.Units.gridUnit * 9
        Layout.preferredWidth: Kirigami.Units.gridUnit * 17
        Layout.preferredHeight: Kirigami.Units.gridUnit * 11

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing

                ColumnLayout {
                    // The space the weather leaves; a long time (10:00 AM) gets a smaller font.
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 1
                    spacing: 0
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: Qt.formatTime(root.now, Qt.locale().timeFormat(Locale.ShortFormat))
                        font.pixelSize: Kirigami.Units.gridUnit * 2.6
                        font.weight: Font.Light
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: Kirigami.Units.gridUnit * 1.4
                    }
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: root.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
                        opacity: 0.75
                        elide: Text.ElideRight
                    }
                }

                ColumnLayout {
                    visible: root.current !== null
                    Layout.minimumWidth: implicitWidth
                    spacing: 0
                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        Kirigami.Icon {
                            source: root.current ? root.icon(root.current.weather_code, root.current.is_day === 1) : ""
                            implicitWidth: Kirigami.Units.iconSizes.large
                            implicitHeight: Kirigami.Units.iconSizes.large
                        }
                        PlasmaComponents3.Label {
                            text: root.current ? root.degrees(root.current.temperature_2m) : ""
                            font.pixelSize: Kirigami.Units.gridUnit * 2
                        }
                    }
                    PlasmaComponents3.Label {
                        Layout.alignment: Qt.AlignRight
                        text: root.current ? root.words(root.current.weather_code) : ""
                        opacity: 0.75
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Kirigami.Theme.textColor
                opacity: 0.12
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                visible: root.current !== null
                text: root.current ? i18n("%1 · Feels like %2 · Humidity %3% · Wind %4 %5", root.place,
                                          root.degrees(root.current.apparent_temperature),
                                          Math.round(root.current.relative_humidity_2m),
                                          Math.round(root.current.wind_speed_10m), root.fahrenheit ? "mph" : "km/h") : ""
                font: Kirigami.Theme.smallFont
                opacity: 0.75
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.days.length > 0
                Repeater {
                    model: root.days
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            source: root.icon(modelData.code, true)
                            implicitWidth: Kirigami.Units.iconSizes.smallMedium
                            implicitHeight: Kirigami.Units.iconSizes.smallMedium
                        }
                        ColumnLayout {
                            spacing: 0
                            PlasmaComponents3.Label {
                                text: new Date(modelData.day + "T12:00:00").toLocaleDateString(Qt.locale(), "ddd")
                                font: Kirigami.Theme.smallFont
                            }
                            PlasmaComponents3.Label {
                                text: root.degrees(modelData.high) + " " + root.degrees(modelData.low)
                                font: Kirigami.Theme.smallFont
                                opacity: 0.75
                            }
                        }
                    }
                }
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                visible: root.current === null
                text: root.city === "" ? i18n("Set your city in the settings of this widget.")
                      : root.failed ? i18n("The weather is not available right now.") : i18n("Loading the weather…")
                font: Kirigami.Theme.smallFont
                opacity: 0.75
                wrapMode: Text.WordWrap
            }

            Item { Layout.fillHeight: true }
        }

        // The settings of this widget (the city, the temperature unit), shown under the pointer.
        HoverHandler { id: hover }
        PlasmaComponents3.ToolButton {
            anchors.top: parent.top
            anchors.right: parent.right
            icon.name: "configure"
            display: PlasmaComponents3.AbstractButton.IconOnly
            text: i18n("Weather settings")
            opacity: hover.hovered || hovered || root.city === "" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            onClicked: Plasmoid.internalAction("configure").trigger()
            PlasmaComponents3.ToolTip.text: text
            PlasmaComponents3.ToolTip.visible: hovered
        }
    }
}
