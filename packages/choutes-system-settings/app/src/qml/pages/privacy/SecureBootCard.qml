// SPDX-License-Identifier: GPL-3.0-or-later
// Secure Boot: whether it is on, and the two steps to turn it on (add
// ChoutesOS's key, then switch it on in the firmware settings). Shown on
// System > Secure Boot and on Privacy & security > Device security.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

Expander {
    id: secureBootCard
    readonly property bool keyEnrolled: system.choutesKeyStatus === "enrolled"
    readonly property bool keyPending: system.choutesKeyStatus === "pending"
    property bool enrollAttempted: false

    Recovery { id: recovery }
    DiskEncryption { id: encryption }
    ContentDialog {
        id: firmwareDialog
        title: i18nc("@title:window", "Restart to firmware settings?")
        text: i18nc("@info", "Your PC restarts and opens its firmware settings. Save your work first.")
        primaryText: i18nc("@action:button", "Restart now")
        onAccepted: recovery.restartToFirmware()
    }

    ContentDialog {
        id: enrollRestartDialog
        title: i18nc("@title:window", "Restart to add ChoutesOS's key?")
        text: i18nc("@info", "Save your work before you restart. Have your code ready for the blue screen.")
        primaryText: i18nc("@action:button", "Restart now")
        onAccepted: recovery.restartAfterRepair()
    }

    searchId: "secure-boot"
    iconName: "security-high"
    title: i18nc("@label", "Secure Boot")
    description: system.secureBoot === 1 ? i18nc("@info", "On. Only trusted software can start this PC.")
               : system.secureBoot === 0 ? i18nc("@info", "Off. Follow the steps below to stop harmful software from starting before ChoutesOS.")
               : i18nc("@info", "This PC starts in legacy mode, so Secure Boot isn't available.")
    expanded: system.secureBoot === 0
    headerContent: SecurityStatus {
        state: system.secureBoot === 1 ? "success" : system.secureBoot === 0 ? "caution" : "info"
        text: system.secureBoot === 1 ? i18nc("@label a protection that is on", "On")
            : system.secureBoot === 0 ? i18nc("@label a protection that is off", "Off")
            : i18nc("@label", "Not available")
    }

    ExpanderRow {
        visible: system.secureBoot === 1
        title: i18nc("@label", "What it does")
        description: i18nc("@info", "Your PC checks the signature of everything that starts before ChoutesOS: the boot menu and the system itself. Nothing else needs to be done.")
    }
    ExpanderRow {
        visible: system.secureBoot === 0 && !secureBootCard.keyEnrolled
        title: i18nc("@label", "Step 1: Add ChoutesOS's key")
        description: secureBootCard.keyPending
            ? i18nc("@info", "Restart your PC. On the blue screen, select Enroll MOK → Continue → Yes, type the password below, then select Reboot.")
            : secureBootCard.enrollAttempted && !system.kernelBusy
              ? i18nc("@info", "ChoutesOS's key couldn't be queued. Try again.")
              : i18nc("@info", "Add ChoutesOS's key so this PC can start ChoutesOS with Secure Boot on.")
        Button {
            visible: !secureBootCard.keyPending
            enabled: !system.kernelBusy
            text: i18nc("@action:button", "Add ChoutesOS's key")
            onClicked: {
                secureBootCard.enrollAttempted = true
                system.enrollChoutesKey()
            }
        }
        ColumnLayout {
            visible: secureBootCard.keyPending
            spacing: Theme.s2
            TextEdit {
                id: enrollmentCode
                visible: text !== ""
                text: system.enrollCode
                font: Theme.titleLarge
                color: Theme.text
                readOnly: true
                selectByMouse: true
            }
            Button {
                visible: enrollmentCode.visible
                text: i18nc("@action:button", "Copy password")
                onClicked: {
                    enrollmentCode.selectAll()
                    enrollmentCode.copy()
                    enrollmentCode.deselect()
                }
            }
            Button {
                text: i18nc("@action:button", "Restart now")
                onClicked: enrollRestartDialog.open()
            }
        }
    }
    ExpanderRow {
        visible: system.secureBoot === 0 && secureBootCard.keyEnrolled
        title: i18nc("@label", "Step 2: Turn on Secure Boot")
        description: encryption.setupMode
            ? i18nc("@info", "1. Restart your PC into its firmware settings.\n2. Find Secure Boot, often under Boot or Security.\n3. Choose to restore the factory keys, then set Secure Boot to Enabled.\n4. Save your changes and exit. ChoutesOS starts as usual.")
            : i18nc("@info", "1. Restart your PC into its firmware settings.\n2. Find Secure Boot, often under Boot or Security.\n3. Set it to Enabled and keep the standard keys.\n4. Save your changes and exit. ChoutesOS starts as usual.")
    }
    ExpanderRow {
        visible: system.secureBoot === 0 && secureBootCard.keyEnrolled
        title: i18nc("@label", "Firmware settings")
        description: recovery.firmwareAvailable ? i18nc("@info", "Your PC can open them for you when it restarts.")
                                                : i18nc("@info", "Press the key your PC shows when it starts, often F2, F10, Del or Esc.")
        Button {
            visible: recovery.firmwareAvailable
            text: i18nc("@action:button", "Restart to firmware settings")
            onClicked: firmwareDialog.open()
        }
    }
}
