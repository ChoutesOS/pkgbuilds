/*
    ChoutesOS login and lock screens: the weather now, as a glass pill under the clock.
    The service choutes-weather (a timer, every 30 minutes) asks Open-Meteo and keeps the answer
    in /var/lib/choutes/weather/Weather.qml (data only). Nothing is shown while there is no
    answer, or when the last one is older than 6 hours (no network).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Item {
    id: weather
    property var theme: null
    property Item frost: null
    property int order: 1
    property string file: "/var/lib/choutes/weather/Weather.qml"

    function px(n) { return theme ? theme.px(n) : n; }

    readonly property var now: loader.item
    readonly property bool shown: now !== null && now.ok === true
                                  && Date.now() - Date.parse(now.updated) < 6 * 3600 * 1000
    visible: shown
    width: pill.width
    height: shown ? pill.height : 0

    // Read the file again every 10 minutes (a new address, so QML does not keep the old one).
    property int round: 0
    Timer {
        // Every 30 seconds until the first report is there (the report comes 30 seconds after boot), then every 10 minutes.
        interval: weather.shown ? 600000 : 30000
        repeat: true
        running: true
        onTriggered: weather.round++
    }
    Loader {
        id: loader
        visible: false
        source: "file://" + weather.file + "?v=" + weather.round
    }

    // WMO weather codes (Open-Meteo): the words and the icon.
    function words(code) {
        if (code === 0) return qsTr("Clear");
        if (code === 1) return qsTr("Mostly clear");
        if (code === 2) return qsTr("Partly cloudy");
        if (code === 3) return qsTr("Cloudy");
        if (code === 45 || code === 48) return qsTr("Fog");
        if (code >= 51 && code <= 57) return qsTr("Drizzle");
        if (code >= 61 && code <= 67) return qsTr("Rain");
        if (code >= 71 && code <= 77) return qsTr("Snow");
        if (code >= 80 && code <= 82) return qsTr("Showers");
        if (code === 85 || code === 86) return qsTr("Snow showers");
        if (code >= 95) return qsTr("Thunderstorm");
        return "";
    }
    function icon(code, day) {
        if (code <= 1) return day ? "sun" : "moon";
        if (code === 2) return day ? "cloudSun" : "cloudMoon";
        if (code === 3) return "cloud";
        if (code === 45 || code === 48) return "fog";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "snow";
        if (code >= 95) return "storm";
        return "rain";
    }

    GlassCard {
        id: pill
        theme: weather.theme
        frost: weather.frost
        order: weather.order
        entering: weather.shown
        padding: weather.px(12)
        radius: height / 2
        width: row.implicitWidth + 2 * padding + weather.px(10)
        Row {
            id: row
            x: weather.px(5)
            spacing: weather.px(12)
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                name: weather.now ? weather.icon(weather.now.code, weather.now.day) : "sun"
                size: weather.px(30)
                lineWidth: 1.8
                color: weather.theme ? weather.theme.accentText : "#C9B3FF"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: weather.now ? weather.now.temperature + "°" : ""
                color: weather.theme ? weather.theme.text : "#FFFFFF"
                font.family: "Inter"
                font.pixelSize: weather.px(28)
                font.weight: Font.DemiBold
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: weather.px(1)
                Text {
                    text: weather.now ? weather.words(weather.now.code) : ""
                    color: weather.theme ? weather.theme.text : "#FFFFFF"
                    font.family: "Inter"
                    font.pixelSize: weather.px(14)
                    font.weight: Font.DemiBold
                    textFormat: Text.PlainText
                }
                Text {
                    text: weather.now ? qsTr("%1  ·  H %2°  L %3°").arg(weather.now.place).arg(weather.now.high).arg(weather.now.low) : ""
                    color: weather.theme ? weather.theme.textMuted : "#D9D5E6"
                    font.family: "Inter"
                    font.pixelSize: weather.px(13)
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
