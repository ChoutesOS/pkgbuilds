// ChoutesOS default desktop: the ChoutesOS wallpaper Choutes Night (choutes-wallpapers 5.2.0,
// the same on every computer), the clock and weather widget (above) and the taskbar: three
// round floating bars, the menu and the search bar on the left, the apps in the middle, the tray
// and the clock on the right.

var wallpaper = "file:///usr/share/wallpapers/Choutes-Night/";
var desktopsArray = desktopsForActivity(currentActivity());
for (var i = 0; i < desktopsArray.length; i++) {
    var desktop = desktopsArray[i];
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", wallpaper);
    choutesWeather(desktop);
}

// The three round bars of the taskbar (choutes-taskbar.js).
var left = choutesBar("left", "bottom");
var middle = choutesBar("center", "bottom", left.screen, left.height);
var right = choutesBar("right", "bottom", left.screen, left.height);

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

// The ChoutesOS menu button and the favourites of the menu, then the search bar, on the left.
var launcher = left.addWidget("org.choutes.menu");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", choutesMenuIcon);
launcher.writeConfig("favorites", browser + ",org.kde.dolphin.desktop,choutes-store.desktop,steam.desktop,"
    + "vesktop.desktop,com.spotify.Client.desktop,org.kde.kate.desktop,systemsettings.desktop");

var search = left.addWidget("org.choutes.search");
search.globalShortcut = "Alt+Space";

// The pinned and open apps in the middle.
var tasks = middle.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", "applications:org.kde.dolphin.desktop,applications:" + browser + ",applications:steam.desktop,applications:choutes-store.desktop,applications:systemsettings.desktop");
tasks.writeConfig("fill", "false");

// The tray (with the battery), the clock and the notifications on the right.
var tray = right.addWidget("org.kde.plasma.systemtray");

var clock = right.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", "true");
clock.writeConfig("dateDisplayFormat", "BelowTime");
clock.writeConfig("dateFormat", "shortDate");
clock.writeConfig("autoFontAndSize", "false");
clock.writeConfig("fontSize", "9");
clock.writeConfig("fontWeight", "400");

right.addWidget("org.kde.plasma.notifications");
choutesTrayNoBell(tray);

// No Edit Mode (choutes-taskbar.js).
choutesLock();
