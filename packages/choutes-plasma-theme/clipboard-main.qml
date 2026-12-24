/*
    SPDX-FileCopyrightText: 2014 Martin Gräßlin <mgraesslin@kde.org>
    SPDX-FileCopyrightText: 2014 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2026 ChoutesOS <admin@choutes.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
// ChoutesOS clipboard: the clipboard history keeps working and opens with Win+V (Meta+V), but it
// has no icon on the taskbar. It is Plasma's clipboard (the same history and popup), started by
// this hidden entry of the system tray instead of the clipboard icon, which ChoutesOS turns off.

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.clipboard as Private

PlasmoidItem {
    id: main

    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    preferredRepresentation: compactRepresentation
    compactRepresentation: Item {}
    fullRepresentation: Item {}

    // Starts the clipboard history and its Win+V popup.
    Private.KlipperInterface {
        id: klipper
    }

    // The clipboard icon of Plasma is turned off in this system tray, so the history is not
    // shown on the taskbar. It stays known, so the system tray does not add it again.
    function choutesNoClipboardIcon() {
        const tray = Plasmoid.containment
        if (!tray || tray.pluginName !== "org.kde.plasma.private.systemtray") {
            return
        }
        const config = tray.configuration
        const plasma = "org.kde.plasma.clipboard"
        const extra = config.extraItems || []
        if (extra.indexOf(plasma) !== -1) {
            config.extraItems = extra.filter(id => id !== plasma)
        }
        const known = config.knownItems || []
        if (known.indexOf(plasma) === -1) {
            config.knownItems = known.concat([plasma])
        }
        for (const key of ["shownItems", "hiddenItems"]) {
            const list = config[key] || []
            if (list.indexOf(plasma) !== -1) {
                config[key] = list.filter(id => id !== plasma)
            }
        }
    }

    Component.onCompleted: {
        Plasmoid.removeInternalAction("configure")
        choutesNoClipboardIcon()
    }
}
