
// ChoutesOS default desktop: the ChoutesOS wallpaper (white contour lines with ChoutesOS
// Light, black ones with ChoutesOS Dark) and the taskbar of three islands (above).

var wallpaper = "file:///usr/share/wallpapers/Choutes/";
var desktopsArray = desktopsForActivity(currentActivity());
for (var i = 0; i < desktopsArray.length; i++) {
    var desktop = desktopsArray[i];
    // Random wallpapers (pack 220): every wallpaper of the system, a new one every 30 minutes,
    // in random order; the ChoutesOS wallpaper is the first one shown.
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", wallpaper);
    desktop.wallpaperPlugin = "org.kde.slideshow";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.slideshow", "General"];
    desktop.writeConfig("Image", wallpaper);
    desktop.writeConfig("SlidePaths", "/usr/share/wallpapers/");
    desktop.writeConfig("SlideInterval", 1800);
    desktop.writeConfig("SlideshowMode", 0);
}

choutesTaskbar(0, choutesDefaultLaunchers(), "");
