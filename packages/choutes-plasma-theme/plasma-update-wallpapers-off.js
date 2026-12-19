// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.19.1 (19 Dec 2026). The ChoutesOS wallpapers are taken out for a
// while (choutes-wallpapers 5.2.0 installs none), so every desktop that showed a ChoutesOS
// wallpaper, or the ChoutesOS slideshow of /usr/share/wallpapers, gets the plain ChoutesOS colour
// instead of a picture that is no longer there. Wallpapers and slideshows of the user's own
// pictures are not changed.

var colour = "21,19,31";   // ChoutesOS dark (#15131F)

function choutesPicture(value) {
    var s = String(value || "");
    if (s === "Choutes")
        return true;
    s = s.replace(/^file:\/\//, "");
    return s.indexOf("/usr/share/wallpapers/Choutes") === 0
        || s.indexOf("/usr/share/backgrounds/choutes") === 0;
}

function choutesSlideshow(paths) {
    var list = (typeof paths === "object" && paths !== null && paths.length !== undefined)
        ? paths : String(paths || "").split(",");
    var seen = 0;
    for (var p = 0; p < list.length; p++) {
        var path = String(list[p]).trim().replace(/^file:\/\//, "");
        if (path === "")
            continue;
        seen++;
        if (path.indexOf("/usr/share/wallpapers") !== 0 && path.indexOf("/usr/share/backgrounds/choutes") !== 0)
            return false;   // a folder of the user's own pictures
    }
    return seen > 0;
}

var all = desktops();
for (var i = 0; i < all.length; i++) {
    var desktop = all[i];
    var plain = false;
    if (desktop.wallpaperPlugin === "org.kde.image") {
        desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
        var image = desktop.readConfig("Image", "");
        plain = String(image) === "" || choutesPicture(image);
    } else if (desktop.wallpaperPlugin === "org.kde.slideshow") {
        desktop.currentConfigGroup = ["Wallpaper", "org.kde.slideshow", "General"];
        plain = choutesSlideshow(desktop.readConfig("SlidePaths", ""));
    }
    if (!plain)
        continue;
    desktop.wallpaperPlugin = "org.kde.color";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.color", "General"];
    desktop.writeConfig("Color", colour);
}
