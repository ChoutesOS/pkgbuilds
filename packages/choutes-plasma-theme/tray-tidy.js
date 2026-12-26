
// ChoutesOS tray tidy and lock (choutes-plasma-theme 0.22.0), sent to the running desktop by
// /usr/lib/choutes/tray-tidy after Plasma starts and after a new look: where the taskbar has the
// ChoutesOS quick settings, the system tray has no network, volume, battery, Bluetooth or
// brightness icons of its own. A tray made while Plasma starts is not ready when the layout is
// made, so the layout alone cannot take them out.
var choutesTidyQuick = false, choutesTidyTrays = [];
var choutesTidyBars = panels();
for (var p = 0; p < choutesTidyBars.length; p++) {
    var choutesTidyWidgets = choutesTidyBars[p].widgets();
    for (var w = 0; w < choutesTidyWidgets.length; w++) {
        if (choutesTidyWidgets[w].type === "org.choutes.quicksettings")
            choutesTidyQuick = true;
        else if (choutesTidyWidgets[w].type === "org.kde.plasma.systemtray")
            choutesTidyTrays.push(choutesTidyWidgets[w]);
    }
}
if (choutesTidyQuick && choutesTidyTrays.length > 0) {
    choutesUnlock();
    for (var t = 0; t < choutesTidyTrays.length; t++) {
        try {
            choutesTrayDrop(choutesTidyTrays[t], choutesTrayShellItems);
        } catch (error) {
            print("ChoutesOS: tray " + error);
        }
    }
    choutesLock();
}
// Every login: the desktop, the taskbar and every widget are locked again, so no Edit Mode, Add
// Widgets or panel settings can come back, whatever changed the desktop since (a new look, an old
// account, a widget added by a script).
choutesLock();
print("ChoutesOS: desktop locked");
