// SPDX-License-Identifier: GPL-3.0-or-later
// System › About › Hardware details: one card per part of the PC. Each
// shows what that part's tool reads, in a box here with a Copy button;
// a part whose tool is not installed is not listed.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "System"), target: "system" },
             { text: i18nc("@title settings page", "About"), target: "system/about" },
             { text: i18nc("@title settings page", "Hardware details") }]

    DeviceInfo { id: device }

    // a part is listed only when its view is installed (and the battery
    // only on a PC that has one)
    function shown(module) {
        return device.hasDetails(module) && (module !== "kcm_energyinfo" || Router.has("battery"))
    }
    function anyShown(modules) {
        return modules.some(m => page.shown(m))
    }
    readonly property var allModules: ["kcm_cpu", "kcm_memory", "kcm_vulkan", "kcm_egl", "kcm_edid", "kcm_disks",
                                       "kcm_block_devices", "kcm_usb", "kcm_pci", "kcm_audio_information",
                                       "kcm_energyinfo", "kcm_firmware_security"]

    Text {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.s3
        font: Theme.body
        color: Theme.textSecondary
        wrapMode: Text.Wrap
        text: i18nc("@info", "Every detail about the parts of your PC, for when you need to look closer, or to send to someone who helps you.")
    }

    SectionHeader {
        visible: page.anyShown(["kcm_cpu", "kcm_memory"])
        text: i18nc("@title", "Processor and memory")
    }

    Card {
        visible: page.shown("kcm_cpu")
        iconName: "org.choutes.settings-hardware"
        iconFallback: "cpu"
        title: i18nc("@title", "Processor")
        description: device.processor !== "" ? device.processor : i18nc("@info", "Model, cores, speed and features")
        searchId: "hardware-processor"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_cpu", title)
    }

    Card {
        visible: page.shown("kcm_memory")
        iconName: "org.choutes.settings-hardware"
        iconFallback: "memory"
        title: i18nc("@title", "Memory")
        description: device.memory !== "" ? device.memory : i18nc("@info", "How the memory is used")
        searchId: "hardware-memory"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_memory", title)
    }

    SectionHeader {
        visible: page.anyShown(["kcm_vulkan", "kcm_egl", "kcm_edid"])
        text: i18nc("@title", "Graphics and displays")
    }

    Card {
        visible: page.shown("kcm_vulkan")
        iconName: "org.choutes.settings-graphics"
        iconFallback: "video-display"
        title: i18nc("@title", "Graphics (Vulkan)")
        description: device.graphics.length > 0 ? device.graphics.join(", ") : i18nc("@info", "What the graphics card can do for games")
        searchId: "hardware-vulkan"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_vulkan", title)
    }

    Card {
        visible: page.shown("kcm_egl")
        iconName: "org.choutes.settings-graphics"
        iconFallback: "video-display"
        title: i18nc("@title", "Graphics (OpenGL)")
        description: i18nc("@info", "The drivers and versions apps draw with")
        searchId: "hardware-opengl"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_egl", title)
    }

    Card {
        visible: page.shown("kcm_edid")
        iconName: "org.choutes.settings-display"
        iconFallback: "video-display"
        title: i18nc("@title", "Monitors")
        description: i18nc("@info", "What each monitor says about itself")
        searchId: "hardware-monitors"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_edid", title)
    }

    SectionHeader {
        visible: page.anyShown(["kcm_disks", "kcm_block_devices"])
        text: i18nc("@title", "Drives")
    }

    Card {
        visible: page.shown("kcm_disks")
        iconName: "org.choutes.settings-storage"
        iconFallback: "drive-harddisk"
        title: i18nc("@title", "Drive health")
        description: i18nc("@info", "Warnings from your drives before they fail")
        searchId: "hardware-drive-health"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_disks", title)
    }

    Card {
        visible: page.shown("kcm_block_devices")
        iconName: "org.choutes.settings-storage"
        iconFallback: "drive-harddisk"
        title: i18nc("@title", "Drives and partitions")
        description: device.disks.length > 0 ? device.disks.join(", ") : i18nc("@info", "Every drive and how it is divided")
        searchId: "hardware-drives"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_block_devices", title)
    }

    SectionHeader {
        visible: page.anyShown(["kcm_usb", "kcm_pci", "kcm_audio_information", "kcm_energyinfo"])
        text: i18nc("@title", "Devices")
    }

    Card {
        visible: page.shown("kcm_usb")
        iconName: "org.choutes.settings-devices"
        iconFallback: "drive-removable-media-usb"
        title: i18nc("@title", "USB devices")
        description: i18nc("@info", "Everything plugged into a USB port")
        searchId: "hardware-usb"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_usb", title)
    }

    Card {
        visible: page.shown("kcm_pci")
        iconName: "org.choutes.settings-devices"
        iconFallback: "preferences-system-hardware"
        title: i18nc("@title", "Internal devices")
        description: i18nc("@info", "Cards and chips inside the PC")
        searchId: "hardware-pci"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_pci", title)
    }

    Card {
        visible: page.shown("kcm_audio_information")
        iconName: "org.choutes.settings-sound-devices"
        iconFallback: "audio-card"
        title: i18nc("@title", "Sound devices")
        description: i18nc("@info", "Sound cards, outputs and inputs")
        searchId: "hardware-sound"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_audio_information", title)
    }

    Card {
        visible: page.shown("kcm_energyinfo")
        iconName: "org.choutes.settings-power"
        iconFallback: "battery"
        title: i18nc("@title", "Battery")
        description: i18nc("@info", "Charge, health and use of the battery")
        searchId: "hardware-battery"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_energyinfo", title)
    }

    SectionHeader {
        visible: page.anyShown(["kcm_firmware_security"])
        text: i18nc("@title", "Security")
    }

    Card {
        visible: page.shown("kcm_firmware_security")
        iconName: "org.choutes.settings-device-security"
        iconFallback: "security-high"
        title: i18nc("@title", "Firmware security")
        description: i18nc("@info", "How well the firmware of this PC protects it")
        searchId: "hardware-firmware"
        clickable: true
        actionGlyph: "chevron-right"
        onClicked: details.show("kcm_firmware_security", title)
    }

    EmptyState {
        Layout.fillWidth: true
        visible: !page.anyShown(page.allModules)
        title: i18nc("@info", "No hardware details here")
        message: i18nc("@info", "The details of the parts of this PC can't be shown right now.")
    }

    HardwareDetailsDialog {
        id: details
        device: device
    }
}
