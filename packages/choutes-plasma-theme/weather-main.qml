/*
    ChoutesOS weather: the weather where you are, on the rust-glass background of the ChoutesOS
    Plasma style. The time and the date are on the taskbar, so this widget shows only the weather.
    Weather from Open-Meteo (open-meteo.com, no account), fetched by /usr/lib/choutes/weather-widget:
    only the city name and its coordinates are sent. The last weather is kept, so it shows at once
    when the desktop starts, and a request that fails or hangs (no network yet after a restart) is
    asked again soon instead of leaving "Loading" on the screen.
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

    property string city: Plasmoid.configuration.city.trim()
    property string place: ""
    property var current: null
    property var days: []
    property bool failed: false
    property bool noPlace: false
    // Tries since the last answer; the next try comes sooner while the network is coming up.
    property int tries: 0
    property string running: ""
    readonly property string latitude: Plasmoid.configuration.latitude
    readonly property string longitude: Plasmoid.configuration.longitude
    readonly property string timeZone: timeSource.data.Local ? String(timeSource.data.Local["Timezone"] || "") : ""
    // Fahrenheit only where it is used: many computers outside the US have the en_US locale.
    readonly property bool fahrenheit: Plasmoid.configuration.unit === 2
        || (Plasmoid.configuration.unit === 0 && Qt.locale().measurementSystem === Locale.ImperialUSSystem
            && timeZone.startsWith("America/"))

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    toolTipMainText: current ? degrees(current.temperature_2m) + " " + words(current.weather_code) : i18n("Weather")
    toolTipSubText: place

    P5Support.DataSource {
        id: timeSource
        engine: "time"
        connectedSources: ["Local"]
    }

    P5Support.DataSource {
        id: helper
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source !== root.running)
                return;
            root.running = "";
            timeout.stop();
            let answer = null;
            try {
                answer = JSON.parse(String(data.stdout || "").trim());
            } catch (error) {
                answer = { error: "helper" };
            }
            root.show(answer, true);
        }
    }

    function quote(text) {
        return "'" + String(text).replace(/'/g, "'\\''") + "'";
    }

    function show(answer, fresh) {
        if (!answer || answer.error) {
            root.noPlace = answer && answer.error === "no-place";
            root.failed = true;
            root.tries++;
            retry.interval = Math.min(5 * 60, 20 * root.tries) * 1000;
            retry.restart();
            if (answer && answer.detail)
                console.warn("ChoutesOS weather:", answer.detail);
            return;
        }
        root.place = answer.place || root.city;
        root.current = answer.current;
        root.days = answer.days || [];
        root.failed = false;
        root.noPlace = false;
        if (fresh) {
            root.tries = 0;
            Plasmoid.configuration.lastWeather = JSON.stringify({ key: root.key(), at: Date.now(), place: answer.place,
                                                                current: answer.current, days: answer.days });
        }
    }

    function key() {
        return [root.city, root.latitude, root.longitude, root.fahrenheit ? "f" : "c"].join("|");
    }

    function load() {
        retry.stop();
        if (root.running !== "")
            helper.disconnectSource(root.running);
        // The same command twice would not run again: a counter makes each one new.
        root.running = "/usr/lib/choutes/weather-widget " + quote(root.city) + " " + quote(root.latitude) + " "
            + quote(root.longitude) + " " + (root.fahrenheit ? "f" : "c") + " # " + Date.now();
        helper.connectSource(root.running);
        timeout.restart();
    }

    // The helper gives up after 15 seconds a request; this is only in case it never answers.
    Timer {
        id: timeout
        interval: 60 * 1000
        onTriggered: {
            if (root.running !== "")
                helper.disconnectSource(root.running);
            root.running = "";
            root.show({ error: "timeout" }, true);
        }
    }

    Timer {
        id: retry
        onTriggered: root.load()
    }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.load()
    }

    onCityChanged: Qt.callLater(load)
    onLatitudeChanged: Qt.callLater(load)
    onLongitudeChanged: Qt.callLater(load)
    onFahrenheitChanged: Qt.callLater(load)
    Component.onCompleted: {
        try {
            const last = JSON.parse(Plasmoid.configuration.lastWeather || "null");
            // The last weather of the same place, from the last 12 hours.
            if (last && last.key === key() && Date.now() - last.at < 12 * 3600 * 1000)
                show(last, false);
        } catch (error) {
        }
        load();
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
        Layout.minimumWidth: Kirigami.Units.gridUnit * 13
        Layout.minimumHeight: Kirigami.Units.gridUnit * 7
        Layout.preferredWidth: Kirigami.Units.gridUnit * 17
        Layout.preferredHeight: Kirigami.Units.gridUnit * 9

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing
            visible: root.current !== null

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon {
                    source: root.current ? root.icon(root.current.weather_code, root.current.is_day === 1) : ""
                    implicitWidth: Kirigami.Units.iconSizes.huge
                    implicitHeight: Kirigami.Units.iconSizes.huge
                }
                PlasmaComponents3.Label {
                    text: root.current ? root.degrees(root.current.temperature_2m) : ""
                    font.pixelSize: Kirigami.Units.gridUnit * 2.6
                    font.weight: Font.Light
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: root.current ? root.words(root.current.weather_code) : ""
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: root.place
                        opacity: 0.75
                        elide: Text.ElideRight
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
                text: root.current ? i18n("Feels like %1 · Humidity %2% · Wind %3 %4",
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

            Item { Layout.fillHeight: true }
        }

        // Before the first weather: what is happening, in a word.
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.gridUnit * 2
            visible: root.current === null
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                source: "weather-few-clouds"
                implicitWidth: Kirigami.Units.iconSizes.large
                implicitHeight: Kirigami.Units.iconSizes.large
                opacity: 0.6
            }
            PlasmaComponents3.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.noPlace ? i18n("Set your city in the settings of this widget.")
                      : root.failed ? i18n("Waiting for the internet…") : i18n("Getting the weather…")
                opacity: 0.75
                wrapMode: Text.WordWrap
            }
        }

        // The settings of this widget (the city, the temperature unit), shown under the pointer.
        HoverHandler { id: hover }
        PlasmaComponents3.ToolButton {
            anchors.top: parent.top
            anchors.right: parent.right
            icon.name: "configure"
            display: PlasmaComponents3.AbstractButton.IconOnly
            text: i18n("Weather settings")
            opacity: hover.hovered || hovered || root.noPlace ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            onClicked: Plasmoid.internalAction("configure").trigger()
            PlasmaComponents3.ToolTip.text: text
            PlasmaComponents3.ToolTip.visible: hovered
        }
    }
}
