// ChoutesOS taskbar (design of 2026-12-13): three floating islands at the bottom of the screen
// instead of one long panel. Each island is its own Plasma panel, as wide as what it holds:
//   left    the ChoutesOS menu button (it opens the menu, nothing else) and the search box
//           (a click or Meta+S opens a real search: applications, files, settings, calculator);
//   centre  the pinned and running applications, close together;
//   right   the system tray (network, sound, battery, notifications) and the clock with the date.
// The islands hide while a window covers them ("dodge windows") and come back when the
// pointer touches the bottom edge of the screen below them: only the island under the
// pointer comes back (left, centre, or right).
// This file is the start of both the panel layout of new users (layout.js) and the update of
// existing users (plasma-update-0.20.0.js); the PKGBUILD joins them.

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

// The height follows the screen (logical pixels, after scaling), as before: 40 up to 800,
// 42 up to 1080, 44 up to 1440, and 48 above.
function choutesIslandHeight(screen) {
    var screenHeight = 1080;
    try {
        screenHeight = screenGeometry(screen).height;
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    return screenHeight <= 800 ? 40 : screenHeight <= 1080 ? 42 : screenHeight <= 1440 ? 44 : 48;
}

function choutesIsland(screen, align) {
    var island = new Panel;
    try { island.screen = screen; } catch (error) { print("ChoutesOS: screen " + error); }
    island.location = "bottom";
    island.height = choutesIslandHeight(screen);
    island.floating = true;
    island.alignment = align;
    island.lengthMode = "fit";
    island.hiding = "dodgewindows";
    return island;
}

// Makes the three islands on one screen. launchers: the pinned applications of the centre
// island ("applications:x.desktop,..."); favourites: those of the menu (empty: the default ones).
function choutesTaskbar(screen, launchers, favourites) {
    var browser = choutesBrowser();

    var left = choutesIsland(screen, "left");
    var menu = left.addWidget("org.choutes.menu");
    menu.currentConfigGroup = ["General"];
    menu.writeConfig("icon", "choutes-menu");
    menu.writeConfig("favorites", favourites !== "" ? favourites
        : browser + ",org.kde.dolphin.desktop,choutes-store.desktop,steam.desktop,"
          + "vesktop.desktop,com.spotify.Client.desktop,org.kde.kate.desktop,systemsettings.desktop");
    var search = left.addWidget("org.choutes.search");
    try {
        search.globalShortcut = "Meta+S";
    } catch (error) {
        print("ChoutesOS: shortcut " + error);
    }

    var centre = choutesIsland(screen, "center");
    var tasks = centre.addWidget("org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", launchers);
    // Small spacing: the applications close together (Plasma's "Small" icon spacing).
    tasks.writeConfig("iconSpacing", 0);
    // Click on the active window minimizes it, and windows of one application are one icon.
    tasks.writeConfig("minimizeActiveTaskOnClick", true);
    tasks.writeConfig("groupingStrategy", 1);

    var right = choutesIsland(screen, "right");
    right.addWidget("org.kde.plasma.systemtray");
    var clock = right.addWidget("org.kde.plasma.digitalclock");
    clock.currentConfigGroup = ["Appearance"];
    clock.writeConfig("showDate", "true");
    clock.writeConfig("dateDisplayFormat", "BelowTime");
}
