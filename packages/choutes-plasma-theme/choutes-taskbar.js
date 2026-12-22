// ChoutesOS taskbar (0.19.6): two floating glass islands at the bottom of the screen instead
// of one long panel, after modern desktops (Windows 11, macOS):
//   centre  the ChoutesOS menu button and the pinned and running applications, close
//           together, as wide as what they hold;
//   right   the system tray (network, sound, battery, notifications) and the clock with the
//           date.
// On the desktop, the ChoutesOS clock and weather widget (org.choutes.weather) at the top right.
// This file is the start of both the layout of new users (layout.js) and the update of
// existing users (plasma-update-0.19.6.js); the PKGBUILD joins them.

function choutesInstalled(name) {
    try {
        if (typeof applicationExists === "function")
            return applicationExists(name);
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    return true;
}

// The web browser of this computer (chosen in the installer, pack 265): Helium unless another one.
function choutesBrowser() {
    var browsers = ["helium.desktop", "firefox.desktop", "app.zen_browser.zen.desktop", "one.ablaze.floorp.desktop",
                    "com.google.Chrome.desktop", "com.microsoft.Edge.desktop", "com.opera.Opera.desktop",
                    "torbrowser.desktop", "org.ladybird.Ladybird.desktop", "org.mozilla.firefox.desktop"];
    try {
        if (typeof applicationExists === "function") {
            for (var b = 0; b < browsers.length; b++) {
                if (applicationExists(browsers[b]))
                    return browsers[b];
            }
        }
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    return "helium.desktop";
}

// The pinned applications of a new user: Files, the browser, Steam, Software, and Settings,
// only those that are installed.
function choutesDefaultLaunchers() {
    var wanted = ["org.kde.dolphin.desktop", choutesBrowser(), "steam.desktop", "choutes-store.desktop",
                  "systemsettings.desktop"];
    var launchers = [];
    for (var i = 0; i < wanted.length; i++) {
        if (choutesInstalled(wanted[i]))
            launchers.push("applications:" + wanted[i]);
    }
    return launchers.join(",");
}

function choutesDefaultFavourites() {
    return choutesBrowser() + ",org.kde.dolphin.desktop,choutes-store.desktop,steam.desktop,"
        + "vesktop.desktop,com.spotify.Client.desktop,org.kde.kate.desktop,systemsettings.desktop";
}

// The height follows the screen (logical pixels, after scaling): 44 up to 800, 46 up to
// 1080, 48 up to 1440, and 52 above.
function choutesIslandHeight(screen) {
    var screenHeight = 1080;
    try {
        screenHeight = screenGeometry(screen).height;
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    return screenHeight <= 800 ? 44 : screenHeight <= 1080 ? 46 : screenHeight <= 1440 ? 48 : 52;
}

function choutesIsland(screen, align) {
    var island = new Panel;
    try { island.screen = screen; } catch (error) { print("ChoutesOS: screen " + error); }
    island.location = "bottom";
    island.height = choutesIslandHeight(screen);
    island.floating = true;
    island.alignment = align;
    island.lengthMode = "fit";
    return island;
}

// Makes the two islands on one screen. launchers: the pinned applications
// ("applications:x.desktop,..."); favourites: those of the menu.
function choutesTaskbar(screen, launchers, favourites) {
    var centre = choutesIsland(screen, "center");
    var menu = centre.addWidget("org.kde.plasma.kickoff");
    menu.currentConfigGroup = ["General"];
    menu.writeConfig("icon", "choutes-menu");
    menu.writeConfig("favorites", favourites !== "" ? favourites : choutesDefaultFavourites());
    var tasks = centre.addWidget("org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", launchers);
    // The applications close together; a click on the active window minimises it.
    tasks.writeConfig("iconSpacing", 0);
    tasks.writeConfig("minimizeActiveTaskOnClick", true);

    var right = choutesIsland(screen, "right");
    right.addWidget("org.kde.plasma.systemtray");
    var clock = right.addWidget("org.kde.plasma.digitalclock");
    clock.currentConfigGroup = ["Appearance"];
    clock.writeConfig("showDate", "true");
    clock.writeConfig("dateDisplayFormat", "BelowTime");
}

// The clock and weather widget at the top right of a desktop, unless it is there already.
function choutesWeather(desktop) {
    var widgets = desktop.widgets();
    for (var w = 0; w < widgets.length; w++) {
        if (widgets[w].type === "org.choutes.weather")
            return;
    }
    var width = 340, height = 236, x = 1920 - width - 40;
    try {
        x = screenGeometry(desktop.screen).width - width - 40;
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    desktop.addWidget("org.choutes.weather", Math.max(40, x), 40, width, height);
}
