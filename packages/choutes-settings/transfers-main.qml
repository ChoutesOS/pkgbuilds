import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// Runs in the system tray without an icon of its own and opens the transfer window when Dolphin
// copies, moves or deletes files.
PlasmoidItem {
    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    preferredRepresentation: compactRepresentation
    compactRepresentation: Item {}
    fullRepresentation: Item {}

    TransferWindow {
        apps: ["org.kde.dolphin"]
    }
}
