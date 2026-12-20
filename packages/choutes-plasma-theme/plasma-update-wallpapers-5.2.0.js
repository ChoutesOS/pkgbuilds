// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.19.1 (20 Dec 2026). choutes-wallpapers 5.2.0 has the new ChoutesOS
// wallpapers and takes out the old ones and the stock KDE Plasma wallpapers, so every desktop
// that showed a wallpaper of the system (an old ChoutesOS one, a KDE one, or the slideshow of
// /usr/share/wallpapers) gets Choutes Night, the same on every computer. The lock screen gets
// the ChoutesOS login background (Choutes Night Lock) when it showed such a wallpaper.
// Wallpapers and slideshows of the user's own pictures are never changed.

var wallpaper = "file:///usr/share/wallpapers/Choutes-Night/";
var lockBackground = "file:///usr/share/sddm/themes/choutes/background.jpg";
var current = ["Choutes-Night", "Choutes-Day", "Choutes-Stack", "Choutes-Trace", "Choutes-Dusk",
               "Choutes-Prompt", "Choutes-Aurora", "Choutes-Flow", "Choutes-Orbit",
               "Choutes-Night-Lock", "Choutes-Day-Lock"];

// True for a wallpaper of the system that is not one of the new ChoutesOS wallpapers.
function oldSystemPicture(value) {
    var s = String(value || "").trim();
    if (s === "" || s === "Choutes" || s === "Next")
        return true;
    s = s.replace(/^file:\/\//, "");
    if (s.indexOf("/usr/share/backgrounds/choutes") === 0)
        return true;
    if (s.indexOf("/usr/share/wallpapers/") !== 0)
        return false;   // the user's own picture
    var name = s.substring("/usr/share/wallpapers/".length).split("/")[0];
    return current.indexOf(name) < 0;
}

function systemSlideshow(paths) {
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
    var change = false;
    if (desktop.wallpaperPlugin === "org.kde.image") {
        desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
        change = oldSystemPicture(desktop.readConfig("Image", ""));
    } else if (desktop.wallpaperPlugin === "org.kde.slideshow") {
        desktop.currentConfigGroup = ["Wallpaper", "org.kde.slideshow", "General"];
        change = systemSlideshow(desktop.readConfig("SlidePaths", ""));
    } else if (desktop.wallpaperPlugin === "org.kde.color") {
        change = false;   // a plain colour the user chose
    }
    if (!change)
        continue;
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", wallpaper);
}

// Lock screen: only an old picture of the system (an image wallpaper).
try {
    var locker = ConfigFile("kscreenlockerrc", "Greeter");
    var plugin = String(locker.readEntry("WallpaperPlugin") || "org.kde.image");
    if (plugin === "org.kde.image") {
        var general = ConfigFile(ConfigFile(ConfigFile(locker, "Wallpaper"), "org.kde.image"), "General");
        var image = String(general.readEntry("Image") || "");
        if (image !== "" && image !== lockBackground && oldSystemPicture(image))
            general.writeEntry("Image", lockBackground);
    }
} catch (e) {
    print("choutes-wallpapers-5.2.0: lock screen not changed: " + e);
}
