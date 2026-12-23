/*
    The settings that match "Find a setting".
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    id: page
    property var results: settings.search(settings.query)
    title: qsTr("Results for \u201c%1\u201d").arg(settings.query.trim())
    Text {
        visible: page.results.length === 0
        width: parent.width
        topPadding: 8
        text: qsTr("No setting matches. Try other words, such as \u201cwifi\u201d, \u201cvolume\u201d or \u201cwallpaper\u201d.")
        color: theme.c.textMuted
        font.pixelSize: 14
        wrapMode: Text.WordWrap
    }
    Repeater {
        model: page.results
        delegate: SettingsLink {
            required property var modelData
            glyph: modelData.g
            title: modelData.t
            subtitle: modelData.s ? settings.titleOf(modelData.s) + " \u00b7 " + modelData.d : modelData.d
            page: modelData.page || ""
            kcm: modelData.kcm || ""
            app: modelData.app || ""
        }
    }
}
