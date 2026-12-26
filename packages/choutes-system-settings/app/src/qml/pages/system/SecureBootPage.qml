// SPDX-License-Identifier: GPL-3.0-or-later
// System > Secure Boot: whether it is on and how to turn it on, the same
// card as Privacy & security > Device security shows.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "System"), target: "system" },
             { text: i18nc("@title settings page", "Secure Boot") }]

    Component.onCompleted: system.refresh()

    SecureBootCard {
        Layout.fillWidth: true
        expanded: true
    }

    SectionHeader { text: i18nc("@title:group", "Related settings") }
    NavCard {
        Layout.fillWidth: true
        iconName: "security-high"
        iconFallback: "security-high"
        title: i18nc("@title settings page", "Device security")
        description: i18nc("@info", "Device encryption, security chip, firewall")
        target: "privacy/device-security"
    }
}
