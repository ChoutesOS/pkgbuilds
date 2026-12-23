/*
    A row that opens another page of Settings (page) or a KDE settings module inside Settings
    (kcm; the row hides itself when that module is not installed).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

SettingsRow {
    property string page: ""
    property string kcm: ""
    clickable: true
    visible: kcm === "" || backend.hasModule(kcm)
    onClicked: {
        if (page !== "")
            settings.go(page);
        else if (kcm !== "")
            settings.openKcm(kcm, title);
    }
}
