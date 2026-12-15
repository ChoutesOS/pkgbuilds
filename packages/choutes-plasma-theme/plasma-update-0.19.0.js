// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.19.0 (pack 264).
// The task manager of every panel gets the ChoutesOS icons again, as on a new
// installation: Dolphin, the browser, Steam, Software, and System Settings. Computers updated
// from 2026.11.14 and 2026.11.21 kept old icons there (Konsole, Bazaar, Vesktop, an empty icon of
// an application that is no longer installed). Icons of applications that are not installed are
// left out; the menu favourites are not changed.

function installed(name) {
    try {
        if (typeof applicationExists === "function")
            return applicationExists(name);
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    return true;
}
// The browser: Helium, or the one chosen in the installer.
var browsers = ["helium.desktop", "firefox.desktop", "app.zen_browser.zen.desktop", "one.ablaze.floorp.desktop",
                "com.google.Chrome.desktop", "com.microsoft.Edge.desktop", "com.opera.Opera.desktop",
                "torbrowser.desktop", "org.ladybird.Ladybird.desktop", "org.mozilla.firefox.desktop"];
var browser = "helium.desktop";
for (var b = 0; b < browsers.length; b++) {
    if (installed(browsers[b]) && (typeof applicationExists === "function")) { browser = browsers[b]; break; }
}
var wanted = ["org.kde.dolphin.desktop", browser, "steam.desktop", "choutes-store.desktop",
              "systemsettings.desktop"];
var launchers = [];
for (var i = 0; i < wanted.length; i++) {
    if (installed(wanted[i]))
        launchers.push("applications:" + wanted[i]);
}
var bars = panels();
for (var p = 0; p < bars.length; p++) {
    var widgets = bars[p].widgets();
    for (var w = 0; w < widgets.length; w++) {
        var widget = widgets[w];
        if (widget.type !== "org.kde.plasma.icontasks" && widget.type !== "org.kde.plasma.taskmanager")
            continue;
        widget.currentConfigGroup = ["General"];
        widget.writeConfig("launchers", launchers.join(","));
    }
}
