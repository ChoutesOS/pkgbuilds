// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.8.1.
// 1. The window decoration is Breeze again: users who got the ChoutesOS window decoration
//    of version 0.8.0 get Breeze back at the next login.
// 2. The App Store replaces Bazaar and Software Update: on the panel and in the favourites of
//    the application menu.

try {
    var deco = ConfigFile("kwinrc", "org.kde.kdecoration2");
    var theme = String(deco.readEntry("theme"));
    if (theme.indexOf("__aurorae__svg__Choutes") === 0) {
        deco.writeEntry("library", "org.kde.breeze");
        deco.writeEntry("theme", "Breeze");
    }
} catch (error) {
    print("ChoutesOS: " + error);
}

var bars = panels();
for (var p = 0; p < bars.length; p++) {
    var tasks = bars[p].widgets("org.kde.plasma.icontasks");
    for (var t = 0; t < tasks.length; t++) {
        tasks[t].currentConfigGroup = ["General"];
        var launchers = String(tasks[t].readConfig("launchers", ""));
        if (launchers.indexOf("io.github.kolunmi.Bazaar.desktop") >= 0 && launchers.indexOf("choutes-store.desktop") < 0) {
            tasks[t].writeConfig("launchers", launchers.replace("applications:io.github.kolunmi.Bazaar.desktop",
                                                                 "applications:choutes-store.desktop"));
        }
    }
    var menus = bars[p].widgets("org.kde.plasma.kickoff");
    for (var m = 0; m < menus.length; m++) {
        menus[m].currentConfigGroup = ["General"];
        // Still waiting to be added (the update of 0.8.0 in the same start): keep that list.
        var pending = String(menus[m].readConfig("favoritesPortedToKAstats", "true")) === "false";
        var list = pending ? String(menus[m].readConfig("favorites", "")) : "";
        if (list.indexOf("choutes-store.desktop") < 0)
            list = list === "" ? "choutes-store.desktop" : list + ",choutes-store.desktop";
        menus[m].writeConfig("favorites", list);
        // The menu adds the App Store to its favourites the next time it loads.
        menus[m].writeConfig("favoritesPortedToKAstats", "false");
    }
}
