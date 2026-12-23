/*
    A page of Settings that lists its settings (System, Apps, Accounts, Accessibility, Privacy
    & security): each row opens a page of Settings, a KDE settings module or a ChoutesOS app.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import ".."

SettingsPage {
    title: settings.titleOf(settings.page)
    Repeater {
        model: settings.entries(settings.page)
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
