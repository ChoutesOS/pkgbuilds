/*
    A row that opens something: another page of Settings (page), a KDE settings module in its
    own window (kcm; the row hides itself when that module is not installed), or another ChoutesOS
    application (app: store, updates, cleaner, restore, drivers).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

SettingsRow {
    property string page: ""
    property string kcm: ""
    property string app: ""
    clickable: true
    external: kcm !== "" || app !== ""
    visible: kcm === "" || backend.hasModule(kcm)
    onClicked: {
        if (page !== "")
            settings.go(page);
        else if (kcm !== "")
            backend.openModule(kcm);
        else if (app !== "")
            backend.openApp(app);
    }
}
