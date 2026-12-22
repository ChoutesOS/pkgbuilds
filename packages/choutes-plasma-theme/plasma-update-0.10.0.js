// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.10.0 (ChoutesOS 2026.11.07).
// Konsole is no longer pinned to the task manager: updates and applications are found in the
// Software. Everything else the user pinned stays. The favourites of the menu are
// changed before Plasma starts (/usr/lib/choutes/favorites-fix).

var bars = panels();
for (var p = 0; p < bars.length; p++) {
    var widgets = bars[p].widgets();
    for (var w = 0; w < widgets.length; w++) {
        var widget = widgets[w];
        if (widget.type !== "org.kde.plasma.icontasks" && widget.type !== "org.kde.plasma.taskmanager")
            continue;
        widget.currentConfigGroup = ["General"];
        var launchers = String(widget.readConfig("launchers", ""));
        if (launchers === "")
            continue;
        var kept = launchers.split(",").filter(function (item) {
            return item !== "" && item.indexOf("org.kde.konsole.desktop") < 0;
        });
        if (kept.join(",") !== launchers)
            widget.writeConfig("launchers", kept.join(","));
    }
    var menus = bars[p].widgets("org.kde.plasma.kickoff");
    for (var m = 0; m < menus.length; m++) {
        menus[m].currentConfigGroup = ["General"];
        var list = String(menus[m].readConfig("favorites", ""));
        if (list === "")
            continue;
        var items = list.split(",").filter(function (item) {
            return item !== "" && item.indexOf("org.kde.konsole.desktop") < 0
                && item.indexOf("choutes-welcome.desktop") < 0;
        });
        if (items.join(",") !== list)
            menus[m].writeConfig("favorites", items.join(","));
    }
}
