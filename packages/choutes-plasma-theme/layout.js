// ChoutesOS default desktop: the ChoutesOS wallpaper Choutes Night (choutes-wallpapers 5.2.0,
// the same on every computer), the clock and weather widget (above) and one floating bottom
// panel: the menu and the search bar on the left, the apps in the middle, the tray and the clock
// on the right.

var wallpaper = "file:///usr/share/wallpapers/Choutes-Night/";
var desktopsArray = desktopsForActivity(currentActivity());
for (var i = 0; i < desktopsArray.length; i++) {
    var desktop = desktopsArray[i];
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", wallpaper);
    choutesWeather(desktop);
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

// The search bar next to the menu, then the pinned and open apps in the middle of the taskbar.
panel.addWidget("org.choutes.search");
panel.addWidget("org.kde.plasma.panelspacer");
var tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", "applications:org.kde.dolphin.desktop,applications:" + browser + ",applications:steam.desktop,applications:choutes-store.desktop,applications:systemsettings.desktop");
tasks.writeConfig("fill", "false");
panel.addWidget("org.kde.plasma.panelspacer");

// The tray (with the battery), the clock and Show Desktop on the right.
panel.addWidget("org.kde.plasma.systemtray");

var clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", "true");
clock.writeConfig("dateDisplayFormat", "BelowTime");

panel.addWidget("org.kde.plasma.showdesktop");
