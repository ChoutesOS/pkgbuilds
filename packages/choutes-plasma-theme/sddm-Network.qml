/*
    Network state for the ChoutesOS login screen (plasma-nm). The login screen leaves the
    network button out when this file cannot be loaded.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM

Item {
    width: 0
    height: 0
    PlasmaNM.ConnectionIcon { id: icon }
    PlasmaNM.NetworkStatus { id: status }
    readonly property string iconName: icon.connectionIcon ? String(icon.connectionIcon) : ""
    readonly property bool known: iconName !== ""
    readonly property bool offline: /disconnected|offline|unavailable|limited|error/.test(iconName)
    readonly property string glyph: /wired|ethernet/.test(iconName) && !offline ? "network" : offline ? "wifiOff" : "wifi"
    readonly property string tip: {
        var t = status.activeConnections ? String(status.activeConnections) : "";
        t = t.replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim();
        if (t !== "") return t;
        return offline ? qsTr("Not connected") : status.networkStatus ? String(status.networkStatus) : qsTr("Network");
    }
}
