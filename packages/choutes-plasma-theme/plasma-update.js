// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.8.0.
// 1. A desktop with the ChoutesOS Contour wallpaper (black or white) gets the ChoutesOS
//    wallpaper, which follows light and dark: ChoutesOS Light shows the white contour lines,
//    ChoutesOS Dark the black ones. Other wallpapers are not changed.
// 2. The application menu gets more favourites (added after the ones already there).

var wallpaper = "file:///usr/share/wallpapers/Choutes/";
var all = desktops();
for (var i = 0; i < all.length; i++) {
    var desktop = all[i];
    if (desktop.wallpaperPlugin !== "org.kde.image")
        continue;
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    var image = String(desktop.readConfig("Image", ""));
    if (image.indexOf("Choutes-Contour-Black") >= 0 || image.indexOf("Choutes-Contour-White") >= 0)
        desktop.writeConfig("Image", wallpaper);
}

var favorites = "helium.desktop,org.kde.dolphin.desktop,choutes-store.desktop,steam.desktop,"
    + "vesktop.desktop,com.spotify.Client.desktop,org.kde.kate.desktop,systemsettings.desktop";
var bars = panels();
for (var p = 0; p < bars.length; p++) {
    var menus = bars[p].widgets("org.kde.plasma.kickoff");
    for (var m = 0; m < menus.length; m++) {
        menus[m].currentConfigGroup = ["General"];
        menus[m].writeConfig("favorites", favorites);
        // The menu adds these favourites to its own list the next time it loads.
        menus[m].writeConfig("favoritesPortedToKAstats", "false");
    }
}

