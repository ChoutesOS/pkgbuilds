/*
    Settings of the ChoutesOS clock and weather widget: the place of the weather (found by name
    with the Open-Meteo geocoding service, or the city of the time zone) and the temperature unit.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: page

    property string cfg_city
    property string cfg_latitude
    property string cfg_longitude
    property alias cfg_unit: unit.currentIndex

    property var results: []
    property string searched: ""
    property bool searching: false
    property string message: ""
    readonly property string timeZoneCity: timeSource.data.Local
        ? String(timeSource.data.Local["Timezone City"] || "").replace(/_/g, " ") : ""

    P5Support.DataSource {
        id: timeSource
        engine: "time"
        connectedSources: ["Local"]
    }

    function search() {
        const name = query.text.trim();
        if (name === "")
            return;
        searched = name;
        searching = true;
        message = "";
        results = [];
        const request = new XMLHttpRequest();
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            searching = false;
            let found = [];
            try {
                if (request.status === 200)
                    found = JSON.parse(request.responseText).results || [];
                else
                    message = i18n("The search is not available right now.");
            } catch (error) {
                message = i18n("The search is not available right now.");
            }
            results = found;
            if (found.length === 0 && message === "")
                message = i18n("No place called “%1”.", name);
        };
        request.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=8&format=json&language="
                     + encodeURIComponent(Qt.locale().name.split("_")[0]) + "&name=" + encodeURIComponent(name));
        request.send();
    }

    function describe(place) {
        const parts = [];
        for (const part of [place.name, place.admin1, place.country])
            if (part && parts.indexOf(part) < 0)
                parts.push(part);
        return parts.join(", ");
    }

    function pick(place) {
        cfg_city = place.name;
        cfg_latitude = String(place.latitude);
        cfg_longitude = String(place.longitude);
        results = [];
        message = i18n("The weather of %1 shows once you apply.", describe(place));
        query.text = "";
    }

    Component.onCompleted: query.forceActiveFocus()

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Location:")
            QQC2.Label {
                text: page.cfg_city !== "" ? page.cfg_city
                      : i18n("%1 (the city of your time zone)", page.timeZoneCity !== "" ? page.timeZoneCity : "…")
                font.bold: true
            }
            QQC2.Button {
                visible: page.cfg_city !== ""
                icon.name: "mark-location"
                text: i18n("Use my time zone")
                onClicked: {
                    page.cfg_city = "";
                    page.cfg_latitude = "";
                    page.cfg_longitude = "";
                    page.message = "";
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Find a city:")
            QQC2.TextField {
                id: query
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                placeholderText: i18n("For example Tokyo, Penang or London")
                // Enter searches; with the results of this name shown, Enter picks the first one.
                onAccepted: {
                    if (page.results.length > 0 && text.trim() === page.searched)
                        page.pick(page.results[0]);
                    else
                        page.search();
                }
            }
            QQC2.Button {
                icon.name: "search"
                text: i18n("Search")
                enabled: query.text.trim() !== "" && !page.searching
                onClicked: page.search()
            }
        }

        ColumnLayout {
            visible: page.results.length > 0 || page.searching || page.message !== ""
            Layout.preferredWidth: Kirigami.Units.gridUnit * 20
            spacing: 0
            QQC2.BusyIndicator {
                visible: page.searching
                running: visible
            }
            Repeater {
                model: page.results
                delegate: QQC2.ItemDelegate {
                    required property var modelData
                    Layout.fillWidth: true
                    icon.name: "mark-location"
                    text: page.describe(modelData)
                    onClicked: page.pick(modelData)
                }
            }
            QQC2.Label {
                visible: page.message !== ""
                Layout.fillWidth: true
                text: page.message
                wrapMode: Text.WordWrap
                opacity: 0.75
            }
        }

        QQC2.ComboBox {
            id: unit
            Kirigami.FormData.label: i18n("Temperature:")
            model: [i18n("By your region"), i18n("Celsius"), i18n("Fahrenheit")]
        }
    }
}
