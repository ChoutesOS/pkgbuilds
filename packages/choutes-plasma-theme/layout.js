// ChoutesOS default desktop: the ChoutesOS wallpaper (white contour lines with ChoutesOS
// Light, black ones with ChoutesOS Dark) and one floating bottom panel.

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

var panel = new Panel;
panel.location = "bottom";
panel.floating = true;
// The panel follows the size of the screen (in logical pixels, after scaling), so that it is
// never too large on small screens and laptops: 40 up to 800 pixels high, 42 up to 1080
// (1080p, and 1440p scaled by 1.25 or more), 44 up to 1440, and 48 above.
var screenHeight = 1080;
try {
    screenHeight = screenGeometry(panel.screen).height;
} catch (error) {
    print("ChoutesOS: " + error);
}
panel.height = screenHeight <= 800 ? 40 : screenHeight <= 1080 ? 42 : screenHeight <= 1440 ? 44 : 48;

// The web browser of this computer (chosen in the installer, pack 265): Helium unless another one.
var browser = "helium.desktop";
var browsers = ["helium.desktop", "firefox.desktop", "app.zen_browser.zen.desktop", "one.ablaze.floorp.desktop",
                "com.google.Chrome.desktop", "com.microsoft.Edge.desktop", "com.opera.Opera.desktop",
                "torbrowser.desktop", "org.ladybird.Ladybird.desktop", "org.mozilla.firefox.desktop"];
try {
    if (typeof applicationExists === "function") {
        for (var b = 0; b < browsers.length; b++) {
            if (applicationExists(browsers[b])) { browser = browsers[b]; break; }
        }
    }
} catch (error) {
    print("ChoutesOS: " + error);
}

// The purple ChoutesOS logo on the menu button, and the favourites of the menu.
var launcher = panel.addWidget("org.kde.plasma.kickoff");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "choutes-menu");
launcher.writeConfig("favorites", browser + ",org.kde.dolphin.desktop,choutes-store.desktop,steam.desktop,"
    + "vesktop.desktop,com.spotify.Client.desktop,org.kde.kate.desktop,systemsettings.desktop");

var tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", "applications:org.kde.dolphin.desktop,applications:" + browser + ",applications:steam.desktop,applications:choutes-store.desktop,applications:systemsettings.desktop");

panel.addWidget("org.kde.plasma.marginsseparator");
panel.addWidget("org.kde.plasma.systemtray");

var clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", "true");
clock.writeConfig("dateDisplayFormat", "BelowTime");

panel.addWidget("org.kde.plasma.showdesktop");
