/*
    "Related settings" at the end of a page: the other settings of the same part of Settings.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

Column {
    id: related
    property string section: ""
    property string heading: qsTr("Related settings")
    property var skip: []
    readonly property var items: settings.entries(section).filter(e => skip.indexOf(e.t) < 0 && e.page !== settings.page)
    width: parent ? parent.width : 600
    spacing: 4
    visible: items.length > 0
    SettingsSection { text: related.heading }
    Repeater {
        model: related.items
        delegate: SettingsLink {
            required property var modelData
            glyph: modelData.g
            title: modelData.t
            subtitle: modelData.d
            page: modelData.page || ""
            kcm: modelData.kcm || ""
            app: modelData.app || ""
        }
    }
}
