// SPDX-License-Identifier: GPL-2.0-or-later
// ChoutesOS Power: the power button at the end of the taskbar. A click opens a small list right
// above the button (Lock, Sign Out, Sleep, Restart, Shut Down); picking one does it at once,
// with no second question. The list itself is the only step, in the same place as the button.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.icon: "system-shutdown-symbolic"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: i18n("Power")
    toolTipSubText: i18n("Lock, sign out, sleep, restart or shut down")
    preferredRepresentation: compactRepresentation

    P5Support.DataSource {
        id: run
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }

    function act(command) {
        root.expanded = false;
        // The time makes each command new, so the same entry works more than once.
        run.connectSource(command + " # " + Date.now());
    }

    readonly property var entries: [
        { label: i18n("Lock"), icon: "system-lock-screen-symbolic", command: "loginctl lock-session" },
        { label: i18n("Sign Out"), icon: "system-log-out-symbolic", command: "qdbus6 org.kde.Shutdown /Shutdown logout" },
        { label: i18n("Sleep"), icon: "system-suspend-symbolic", command: "systemctl suspend" },
        { label: i18n("Restart"), icon: "system-reboot-symbolic", command: "qdbus6 org.kde.Shutdown /Shutdown logoutAndReboot" },
        { label: i18n("Shut Down"), icon: "system-shutdown-symbolic", command: "qdbus6 org.kde.Shutdown /Shutdown logoutAndShutdown" }
    ]

    compactRepresentation: MouseArea {
        id: button
        hoverEnabled: true
        activeFocusOnTab: true
        Layout.minimumWidth: Kirigami.Units.iconSizes.medium
        Layout.preferredWidth: height
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        onClicked: root.expanded = !root.expanded
        Keys.onReturnPressed: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded

        // rust-glass motion: the button sinks under the finger and springs back.
        scale: pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.86
            height: width
            radius: width / 2
            color: Kirigami.Theme.textColor
            opacity: root.expanded ? 0.16 : button.containsMouse ? 0.10 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * 0.55)
            height: width
            source: Plasmoid.icon
            active: button.containsMouse
        }
    }

    fullRepresentation: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        Layout.minimumWidth: Kirigami.Units.gridUnit * 11
        Layout.maximumWidth: Layout.minimumWidth
        Layout.minimumHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        Repeater {
            model: root.entries
            PlasmaComponents3.ItemDelegate {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                icon.name: modelData.icon
                text: modelData.label
                onClicked: root.act(modelData.command)
                Keys.onReturnPressed: root.act(modelData.command)
                Component.onCompleted: if (index === 0) forceActiveFocus()
            }
        }
    }
}
