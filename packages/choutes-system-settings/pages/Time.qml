/*
    Time & language: the time now, the time zone, setting the time from the internet, and
    language, formats and keyboard layouts in their own windows (timedatectl).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    title: qsTr("Time & language")

    property var time: backend.get("time") || ({ zone: "", ntp: true, zones: [] })
    property date now: new Date()
    Connections {
        target: backend
        function onChanged(part) { if (part === "time") page.time = backend.get("time") || ({ zone: "", ntp: true, zones: [] }) }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: page.now = new Date() }

    Rectangle {
        width: parent.width
        height: 96
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        Column {
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text { text: Qt.formatTime(page.now, Qt.locale().timeFormat(Locale.ShortFormat)); color: theme.c.text; font.pixelSize: 32; font.weight: Font.DemiBold }
            Text { text: Qt.formatDate(page.now, Qt.locale().dateFormat(Locale.LongFormat)) + (page.time.zone ? " \u00b7 " + page.time.zone : ""); color: theme.c.textMuted; font.pixelSize: 13 }
        }
    }
    SettingsSection { text: qsTr("Date & time") }
    SettingsRow {
        glyph: "refresh"
        title: qsTr("Set time automatically")
        subtitle: qsTr("From the internet")
        Text { text: page.time.ntp ? qsTr("On") : qsTr("Off"); color: theme.c.textMuted; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
        SettingsSwitch {
            checked: page.time.ntp
            anchors.verticalCenter: parent.verticalCenter
            onToggled: (v) => backend.setAutoTime(v)
        }
    }
    SettingsRow {
        glyph: "globe"
        title: qsTr("Time zone")
        SettingsDropdown {
            implicitWidth: 260
            model: page.time.zones.map(z => z.replace(/_/g, " "))
            currentIndex: page.time.zones.indexOf(page.time.zone)
            emptyText: page.time.zone
            onActivated: (i) => backend.setTimeZone(page.time.zones[i])
        }
    }
    SettingsLink { glyph: "clock"; title: qsTr("Date and time in detail"); subtitle: qsTr("Set the time by hand, time servers"); kcm: "kcm_clock" }
    Related { section: "time"; heading: qsTr("Language & region") }
}
