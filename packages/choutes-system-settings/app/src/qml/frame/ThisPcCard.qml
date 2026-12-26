// SPDX-License-Identifier: GPL-3.0-or-later
// "This PC" on the launch screen, beside Updates: the ChoutesOS edition and
// version this PC runs and the device model. Opens System › About.
// Keeps the id home#this-pc.
import QtQuick
import org.choutes.settings

HeroCard {
    id: card

    DeviceInfo { id: info }

    searchId: "this-pc"
    title: info.edition !== "" ? info.edition : "ChoutesOS"
    message: {
        const parts = []
        if (info.version !== "")
            parts.push(i18nc("@info %1 is a version", "Version %1", info.version))
        if (info.model !== "")
            parts.push(info.model)
        return parts.join(" · ")
    }
    iconName: "org.choutes.settings-logo"
    iconFallback: "org.choutes.settings"
    onClicked: Router.navigate("system/about")

    HyperlinkButton {
        font: Theme.captionStrong
        text: i18nc("@action:button opens System > About", "About this PC")
        onClicked: Router.navigate("system/about")
    }
}
