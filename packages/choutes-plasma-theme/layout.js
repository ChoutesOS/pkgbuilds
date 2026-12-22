
// ChoutesOS default desktop: the ChoutesOS wallpaper Choutes Night (choutes-wallpapers 5.2.0,
// the same on every computer), the clock and weather widget, and the taskbar of two glass
// islands (above).

var wallpaper = "file:///usr/share/wallpapers/Choutes-Night/";
var desktopsArray = desktopsForActivity(currentActivity());
for (var i = 0; i < desktopsArray.length; i++) {
    var desktop = desktopsArray[i];
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", wallpaper);
    choutesWeather(desktop);
}

choutesTaskbar(0, choutesDefaultLaunchers(), "");
