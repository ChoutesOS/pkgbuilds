/*
    Network & internet: the connection in use, Wi-Fi on or off, the Wi-Fi networks around
    (connect with the password, disconnect), and the advanced settings (NetworkManager, nmcli).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls
import ".."

SettingsPage {
    id: page
    title: qsTr("Network & internet")

    property var net: backend.get("network") || ({ wifi: false, connections: [], networks: [] })
    property string asking: ""          // the network that asks for its password
    Connections {
        target: backend
        function onChanged(part) { if (part === "network") page.net = backend.get("network") || ({ wifi: false, connections: [], networks: [] }) }
    }
    Timer { interval: 15000; running: true; repeat: true; onTriggered: backend.refresh("network") }

    // The connection in use, large, as in Raye Settings.
    Rectangle {
        id: current
        width: parent.width
        height: 84
        radius: 8
        color: theme.c.surface
        border.width: 1; border.color: theme.c.border
        readonly property var conn: page.net.connections.length ? page.net.connections[0] : null
        Row {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16
            Rectangle {
                width: 48; height: 48; radius: 10
                color: theme.c.accentSoft
                border.width: 1; border.color: theme.c.accentSoftBorder
                SettingsGlyph { anchors.centerIn: parent; name: current.conn && current.conn.kind === "ethernet" ? "network" : "wifi"; size: 24; color: theme.c.accentText }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text { text: current.conn ? current.conn.name : qsTr("Not connected"); color: theme.c.text; font.pixelSize: 17; font.weight: Font.DemiBold }
                Text {
                    text: current.conn ? (current.conn.kind === "ethernet" ? qsTr("Ethernet") : qsTr("Wi-Fi")) + " \u00b7 " + qsTr("Connected") : qsTr("Choose a network below")
                    color: current.conn ? theme.c.successText : theme.c.textMuted
                    font.pixelSize: 13
                }
            }
        }
        SettingsButton {
            visible: current.conn !== null
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Disconnect")
            onClicked: backend.disconnectDevice(current.conn.device)
        }
    }

    SettingsSection { text: qsTr("Wi-Fi") }
    SettingsRow {
        glyph: "wifi"
        title: qsTr("Wi-Fi")
        subtitle: page.net.wifi ? qsTr("%n network(s) found", "", page.net.networks.length) : qsTr("Off")
        Text { text: page.net.wifi ? qsTr("On") : qsTr("Off"); color: theme.c.textMuted; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
        SettingsSwitch {
            checked: page.net.wifi
            anchors.verticalCenter: parent.verticalCenter
            onToggled: (v) => backend.setWifi(v)
        }
    }
    Repeater {
        model: page.net.wifi ? page.net.networks : []
        delegate: Column {
            id: wifi
            required property var modelData
            width: parent.width
            spacing: 4
            SettingsRow {
                indent: 16
                glyph: wifi.modelData.secure ? "lock" : "wifi"
                title: wifi.modelData.ssid
                subtitle: (wifi.modelData.active ? qsTr("Connected") : wifi.modelData.known ? qsTr("Saved") : wifi.modelData.secure ? qsTr("Secured") : qsTr("Open"))
                          + " \u00b7 " + qsTr("Signal %1%").arg(wifi.modelData.signal)
                // Signal in four bars.
                Row {
                    spacing: 2
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            width: 4; height: 5 + index * 4; radius: 1
                            anchors.bottom: parent.bottom
                            color: wifi.modelData.signal > index * 25 ? theme.c.accent : theme.c.track
                        }
                    }
                }
                SettingsButton {
                    visible: !wifi.modelData.active
                    text: qsTr("Connect")
                    primary: page.asking === wifi.modelData.ssid ? false : wifi.modelData.known
                    onClicked: {
                        if (wifi.modelData.secure && !wifi.modelData.known)
                            page.asking = page.asking === wifi.modelData.ssid ? "" : wifi.modelData.ssid;
                        else
                            backend.connectWifi(wifi.modelData.ssid, "");
                    }
                }
            }
            // The password, under the network, with the rust-glass slide.
            Rectangle {
                id: ask
                visible: height > 1
                width: parent.width
                height: page.asking === wifi.modelData.ssid ? 60 : 0
                clip: true
                radius: 6
                color: theme.c.surfaceAlt
                border.width: 1; border.color: theme.c.accentSoftBorder
                Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }
                Row {
                    x: 68
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Rectangle {
                        width: 280; height: 34; radius: 6
                        color: theme.c.surface
                        border.width: password.activeFocus ? 2 : 1
                        border.color: password.activeFocus ? theme.c.accent : theme.c.border
                        Controls.TextField {
                            id: password
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            echoMode: TextInput.Password
                            placeholderText: qsTr("Network password")
                            placeholderTextColor: theme.c.textFaint
                            color: theme.c.text
                            font.pixelSize: 13
                            background: Item { }
                            onAccepted: join.clicked()
                        }
                    }
                    SettingsButton {
                        id: join
                        primary: true
                        text: qsTr("Connect")
                        enabled: password.text.length >= 8
                        onClicked: { backend.connectWifi(wifi.modelData.ssid, password.text); password.text = ""; page.asking = "" }
                    }
                    SettingsButton { text: qsTr("Cancel"); onClicked: { password.text = ""; page.asking = "" } }
                }
            }
        }
    }
    Related { section: "network"; heading: qsTr("More network settings") }
}
