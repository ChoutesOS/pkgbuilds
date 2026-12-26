// SPDX-License-Identifier: GPL-3.0-or-later
// System > Kernel: the Choutes Kernel, the one kernel of ChoutesOS, with its
// NVIDIA drivers and Secure Boot support. System updates install and update
// it at the restart; this page says which kernel runs and which is installed.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "System"), target: "system" },
             { text: i18nc("@title settings page", "Kernel") }]

    KernelInfo { id: kernel }

    readonly property bool newer: kernel.installed !== "" && kernel.available !== "" && kernel.available !== kernel.installed

    InfoBar {
        Layout.fillWidth: true
        open: kernel.loaded && (!kernel.choutes || page.newer)
        severity: "informational"
        closable: false
        title: kernel.installed === "" ? i18nc("@info", "The Choutes Kernel comes with the next system update")
             : !kernel.choutes ? i18nc("@info", "Restart to use the Choutes Kernel")
             : i18nc("@info %1 is a version", "Choutes Kernel %1 is ready in Updates", kernel.available)
        message: i18nc("@info", "Updates installs it when your PC restarts, with its drivers.")
    }

    Card {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-about"
        iconFallback: "preferences-system"
        title: i18nc("@title", "Choutes Kernel")
        description: i18nc("@info", "One kernel for every 64-bit processor, with NVIDIA drivers built for it and Secure Boot support.")
    }
    InfoCard {
        Layout.fillWidth: true
        searchId: "kernel-running"
        title: i18nc("@label", "Running now")
        value: kernel.running
    }
    InfoCard {
        Layout.fillWidth: true
        searchId: "kernel-installed"
        title: i18nc("@label", "Installed version")
        copyable: kernel.installed !== ""
        value: !kernel.loaded ? i18nc("@info", "Checking…")
             : kernel.installed !== "" ? kernel.installed : i18nc("@info", "Not installed yet")
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-update"
        iconFallback: "system-software-update"
        title: i18nc("@title settings page", "Updates")
        description: i18nc("@info", "Kernel updates come with the system updates")
        target: "update"
    }
}
