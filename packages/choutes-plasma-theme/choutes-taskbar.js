// The ChoutesOS taskbar (choutes-plasma-theme 0.19.6, menu 0.21.1): three round glass bars along the bottom
// of the screen, each as long as what it holds. On the left the menu and the search bar, in the
// middle the pinned and open apps, on the right the tray (with the battery), the clock and the
// notifications. The bars move out of the way of a window that covers them, and come back when
// the pointer touches the bottom of the screen under one of them.

// The height of the bars follows the size of the screen (in logical pixels, after scaling), so
// that they are never too large on small screens and laptops: 40 up to 800 pixels high, 44 up to
// 1080 (1080p, and 1440p scaled by 1.25 or more), 46 up to 1440, and 50 above (theme 0.22.0: the
// islands are a little taller, with pill-shaped ends).
function choutesBarHeight(panel) {
    var screenHeight = 1080;
    try {
        screenHeight = screenGeometry(panel.screen).height;
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    return screenHeight <= 800 ? 40 : screenHeight <= 1080 ? 44 : screenHeight <= 1440 ? 46 : 50;
}

// A setting of Settings (kdeglobals [ChoutesOS]). Plasma's copy of kdeglobals is the one from when it
// started, so the helpers that apply a setting at once pass the values on disk now in
// choutesSettingsNow (/usr/lib/choutes/settings-now); without them, Plasma's copy.
function choutesSetting(key, fallback) {
    if (typeof choutesSettingsNow !== "undefined" && choutesSettingsNow.hasOwnProperty(key))
        return String(choutesSettingsNow[key]);
    try {
        var value = ConfigFile("kdeglobals", "ChoutesOS").readEntry(key, fallback);
        return value === undefined || value === null ? fallback : String(value);
    } catch (error) {
        print("ChoutesOS: setting " + key + " " + error);
        return fallback;
    }
}

// How the taskbar hides, from Settings > Personalization > Taskbar ("Hide the taskbar
// automatically", kdeglobals [ChoutesOS] TaskbarAutoHide, on when not set): out of the way of a
// window that covers it and back when the pointer touches the edge, or always shown.
function choutesHiding() {
    return choutesSetting("TaskbarAutoHide", "true").toLowerCase() === "false" ? "none" : "dodgewindows";
}

// The glass of the taskbar follows the rust-glass switch of Settings (kdeglobals [ChoutesOS]
// TransparencyEffects, on when not set): glass when it is on, a solid bar when it is off.
function choutesOpacity() {
    return choutesSetting("TransparencyEffects", "true").toLowerCase() === "false" ? "opaque" : "adaptive";
}

// One round floating bar at the given place ("left", "center" or "right"), as long as its widgets.
function choutesBar(alignment, location, screen, height, hiding) {
    var bar = new Panel;
    if (screen !== undefined && screen >= 0)
        bar.screen = screen;
    bar.location = location;
    bar.floating = true;
    bar.lengthMode = "fit";
    bar.alignment = alignment;
    bar.height = height > 0 ? height : choutesBarHeight(bar);
    bar.hiding = choutesHiding();
    bar.opacity = choutesOpacity();
    return bar;
}

// Copies the settings of one widget to the same kind of widget on another bar.
function choutesCopyConfig(from, to, group, keys) {
    var none = "\u0000";
    from.currentConfigGroup = [group];
    to.currentConfigGroup = [group];
    for (var k = 0; k < keys.length; k++) {
        var value = from.readConfig(keys[k], none);
        if (value !== none)
            to.writeConfig(keys[k], value);
    }
}

// The menu button of the ChoutesOS taskbar.
var choutesMenuIcon = "choutes-start";

// Splits the one long ChoutesOS taskbar of earlier versions into the three bars. The bar itself
// keeps the menu (and its favourites) on the left; the apps, keeping the pinned ones, and the
// tray and the clock move to two new bars. A taskbar that is not the ChoutesOS one (not along the
// top or bottom, already split, without the menu or the apps, or with widgets the user added)
// stays as it is.
function choutesTaskbar(panel) {
    if ((panel.location !== "bottom" && panel.location !== "top") || panel.lengthMode === "fit")
        return;
    var widgets = panel.widgets();
    var menu = null, search = null, tasks = null, tray = null, clock = null, desktop = null, extra = [];
    for (var w = 0; w < widgets.length; w++) {
        var widget = widgets[w], type = widget.type;
        if ((type === "org.kde.plasma.kickoff" || type === "org.choutes.menu") && menu === null)
            menu = widget;
        else if (type === "org.choutes.search" && search === null)
            search = widget;
        else if ((type === "org.kde.plasma.icontasks" || type === "org.kde.plasma.taskmanager") && tasks === null)
            tasks = widget;
        else if (type === "org.kde.plasma.systemtray" && tray === null)
            tray = widget;
        else if (type === "org.kde.plasma.digitalclock" && clock === null)
            clock = widget;
        else if (type === "org.kde.plasma.showdesktop" && desktop === null)
            desktop = widget;
        else if (type === "org.kde.plasma.panelspacer" || type === "org.kde.plasma.marginsseparator")
            extra.push(widget);
        else
            return;     // a widget the user added: leave the taskbar alone
    }
    if (menu === null || tasks === null)
        return;

    var height = panel.height, screen = panel.screen, hiding = panel.hiding;

    var middle = choutesBar("center", panel.location, screen, height, hiding);
    var apps = middle.addWidget(tasks.type);
    choutesCopyConfig(tasks, apps, "General", ["launchers", "groupingStrategy", "groupedTaskVisualization",
        "sortingStrategy", "separateLaunchers", "showOnlyCurrentDesktop", "showOnlyCurrentActivity",
        "showOnlyCurrentScreen", "showOnlyMinimized", "middleClickAction", "wheelEnabled",
        "highlightWindows", "indicateAudioStreams", "iconSpacing", "maxStripes"]);
    apps.currentConfigGroup = ["General"];
    apps.writeConfig("fill", "false");

    var right = choutesBar("right", panel.location, screen, height, hiding);
    var newTray = tray !== null ? right.addWidget("org.kde.plasma.systemtray") : null;
    if (clock !== null) {
        var time = right.addWidget("org.kde.plasma.digitalclock");
        choutesCopyConfig(clock, time, "Appearance", ["showDate", "dateDisplayFormat", "dateFormat",
            "customDateFormat", "use24hFormat", "showSeconds", "displayTimezoneFormat", "showLocalTimezone",
            "selectedTimeZones", "lastSelectedTimezone", "wheelChangesTimezone", "firstDayOfWeek",
            "autoFontAndSize", "fontFamily", "boldText", "italicText", "fontSize", "fontWeight"]);
        choutesClockLook(time);
    }
    right.addWidget("org.kde.plasma.notifications");
    if (newTray !== null)
        choutesTrayNoBell(newTray);

    var moved = [tasks, tray, clock, desktop].concat(extra);
    for (var m = 0; m < moved.length; m++) {
        if (moved[m] !== null)
            moved[m].remove();
    }
    if (search === null)
        search = panel.addWidget("org.choutes.search");
    panel.alignment = "left";
    panel.lengthMode = "fit";
    panel.floating = true;

    // The new menu button, unless the user picked an icon of their own.
    menu.currentConfigGroup = ["General"];
    var icon = String(menu.readConfig("icon", ""));
    var defaults = ["", "undefined", "choutes-menu", "start-here", "start-here-kde", "start-here-kde-plasma",
                    "start-here-symbolic", "start-here-kde-symbolic", "start-here-kde-plasma-symbolic"];
    if (defaults.indexOf(icon) >= 0)
        menu.writeConfig("icon", choutesMenuIcon);
    print("ChoutesOS: taskbar split into three bars " + panel.id + ", " + middle.id + ", " + right.id
          + " (menu icon was " + icon + ")");
}

// The settings of the Application Launcher that the ChoutesOS menu keeps.
var choutesMenuKeys = ["icon", "menuLabel", "appNameFormat", "favorites", "systemFavorites", "primaryActions",
    "favoritesPortedToKAstats", "systemApplications", "paneSwap", "favoritesDisplay", "applicationsDisplay",
    "alphaSort", "pin", "showActionButtonCaptions", "compactMode", "switchCategoryOnHover",
    "highlightNewlyInstalledApps"];

// 0.21.1: the menu of a bar becomes the ChoutesOS menu (org.choutes.menu): the same menu without
// its own search field, because the search bar of the taskbar is next to it. It takes the place,
// settings, favourites (and their order) and shortcut of the Application Launcher it replaces.
function choutesMenu(panel) {
    var widgets = panel.widgets("org.kde.plasma.kickoff");
    for (var w = 0; w < widgets.length; w++) {
        var old = widgets[w], oldId = old.id, index = old.index, shortcut = old.globalShortcut;
        var menu = panel.addWidget("org.choutes.menu");
        choutesCopyConfig(old, menu, "General", choutesMenuKeys);
        menu.currentConfigGroup = ["General"];
        menu.writeConfig("choutesKickoffId", String(oldId));
        old.remove();
        menu.index = index;
        if (shortcut)
            menu.globalShortcut = shortcut;
        print("ChoutesOS: menu " + oldId + " is now the ChoutesOS menu " + menu.id + " on bar " + panel.id);
    }
}

// 0.21.1: the left bar of the ChoutesOS taskbar (the menu and the search bar) is made again as a
// new bar. A left bar split from the long taskbar of 0.19.5 could keep a length of almost nothing
// at some screen sizes (1366x768), so the menu and the search bar did not show. The new bar holds
// the ChoutesOS menu, with the settings, favourites (and their order) and shortcut of the old
// menu, and the search bar. A left bar with other widgets stays as it is.
function choutesLeftBar(panel) {
    if ((panel.location !== "bottom" && panel.location !== "top") || panel.lengthMode !== "fit"
            || panel.alignment !== "left")
        return false;
    var widgets = panel.widgets(), menu = null, search = false;
    for (var w = 0; w < widgets.length; w++) {
        var type = widgets[w].type;
        if ((type === "org.kde.plasma.kickoff" || type === "org.choutes.menu") && menu === null)
            menu = widgets[w];
        else if (type === "org.choutes.search" && !search)
            search = true;
        else
            return false;
    }
    if (menu === null)
        return false;

    menu.currentConfigGroup = ["General"];
    var kickoffId = menu.type === "org.kde.plasma.kickoff" ? String(menu.id)
                  : String(menu.readConfig("choutesKickoffId", "") || menu.id);
    var shortcut = menu.globalShortcut;
    var bar = choutesBar("left", panel.location, panel.screen, panel.height, panel.hiding);
    var newMenu = bar.addWidget("org.choutes.menu");
    choutesCopyConfig(menu, newMenu, "General", choutesMenuKeys);
    newMenu.currentConfigGroup = ["General"];
    newMenu.writeConfig("choutesKickoffId", kickoffId);
    bar.addWidget("org.choutes.search");
    var oldId = panel.id;
    panel.remove();
    if (shortcut)
        newMenu.globalShortcut = shortcut;
    print("ChoutesOS: left bar " + oldId + " made again as " + bar.id + " (menu favourites of " + kickoffId + ")");
    return true;
}


// The clock of the taskbar: the time over the date, both in small even type (not one large
// line), the date in the short form of the language of the computer. 12 or 24 hours stay as the
// user set them.
function choutesClockLook(clock) {
    clock.currentConfigGroup = ["Appearance"];
    clock.writeConfig("showDate", "true");
    clock.writeConfig("dateDisplayFormat", "BelowTime");
    clock.writeConfig("dateFormat", "shortDate");
    clock.writeConfig("autoFontAndSize", "false");
    clock.writeConfig("fontSize", "9");
    clock.writeConfig("fontWeight", "400");
}

// The bell of the taskbar shows the notifications, so the tray next to it has no second one.
// It stays among the known entries, so the tray does not turn it on again by itself.
function choutesTrayNoBell(tray) {
    var id = tray.readConfig("SystrayContainmentId");
    var inner = id ? desktopById(Number(id)) : null;
    if (!inner)
        return;
    inner.currentConfigGroup = ["General"];
    var bell = "org.kde.plasma.notifications";
    var extra = String(inner.readConfig("extraItems", "")).split(",").filter(function (i) { return i && i !== bell; });
    var known = String(inner.readConfig("knownItems", "")).split(",").filter(function (i) { return i; });
    inner.writeConfig("extraItems", extra.join(","));
    if (known.indexOf(bell) < 0)
        known.push(bell);
    inner.writeConfig("knownItems", known.join(","));
}

// The search bar opens with Alt+Space (KRunner, which opened at the top of the screen, no longer
// has it: choutes-favorites-fix).
function choutesSearchShortcut(search) {
    if (!search.globalShortcut)
        search.globalShortcut = "Alt+Space";
}

// 0.22.0: the ChoutesOS shell (choutes-shell). On every bar of the taskbar the menu button and the
// search bar become the ChoutesOS start menu (org.choutes.start: the start button and the search
// box, both opening the start menu), with the shortcut of the old menu. Before the tray comes the
// quick settings pill (org.choutes.quicksettings: network, volume and battery; a click opens Wi-Fi,
// Bluetooth and the other tiles in one panel), so the tray no longer shows those icons itself.
// The clock and the bell become the ChoutesOS clock (org.choutes.clock): the time over the date,
// the number of new notifications, and its own notification pop-ups, kept on the screen above it.
// Without choutes-shell installed, nothing changes.
var choutesTrayShellItems = ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume",
    "org.kde.plasma.battery", "org.kde.plasma.bluetooth", "org.kde.plasma.brightness"];

function choutesTrayDrop(tray, items) {
    var id = tray.readConfig("SystrayContainmentId");
    var inner = id ? desktopById(Number(id)) : null;
    if (!inner)
        return;
    inner.currentConfigGroup = ["General"];
    var extra = String(inner.readConfig("extraItems", "")).split(",").filter(function (i) { return i && items.indexOf(i) < 0; });
    var known = String(inner.readConfig("knownItems", "")).split(",").filter(function (i) { return i; });
    for (var k = 0; k < items.length; k++) {
        if (known.indexOf(items[k]) < 0)
            known.push(items[k]);
    }
    inner.writeConfig("extraItems", extra.join(","));
    inner.writeConfig("knownItems", known.join(","));
    var running = inner.widgets();
    for (var r = 0; r < running.length; r++) {
        if (items.indexOf(running[r].type) >= 0)
            running[r].remove();
    }
}

// The pinned apps of a list ("applications:name.desktop,..."): only the installed ones, so the
// taskbar never shows a blank "?" icon for an app that is not on this computer.
function choutesInstalledLaunchers(list) {
    return list.split(",").filter(function (entry) {
        if (entry.indexOf("applications:") !== 0)
            return entry !== "";
        try {
            return applicationExists(entry.substring("applications:".length));
        } catch (error) {
            return true;
        }
    }).join(",");
}

// Plasma adds and removes widgets only while the desktop is not locked (choutesLock locks it), so
// every script that changes the taskbar or the desktop unlocks it first and locks it again at the end.
function choutesUnlock() {
    try {
        locked = false;
    } catch (error) {
        print("ChoutesOS: unlock " + error);
    }
}

// A fault here never stops the lock that follows it (choutesLock): no Edit Mode, whatever happens.
function choutesShell() {
    choutesUnlock();
    try {
        choutesShellBars();
    } catch (error) {
        print("ChoutesOS: shell " + error);
    }
}

function choutesShellBars() {
    var known = typeof knownWidgetTypes !== "undefined" ? knownWidgetTypes : [];
    var hasStart = known.indexOf("org.choutes.start") >= 0;
    var hasQuick = known.indexOf("org.choutes.quicksettings") >= 0;
    var hasClock = known.indexOf("org.choutes.clock") >= 0;
    if (!hasStart && !hasQuick && !hasClock) {
        print("ChoutesOS: choutes-shell is not installed, the taskbar keeps its menu and tray");
        return;
    }
    var all = panels();
    for (var p = 0; p < all.length; p++) {
        var panel = all[p];
        if (!choutesOursOnly(panel))
            continue;
        panel.locked = false;
        var widgets = panel.widgets(), menu = null, search = [], tray = null, quick = false;
        var clock = null, bells = [], ourClock = false, starts = [];
        for (var w = 0; w < widgets.length; w++) {
            var type = widgets[w].type;
            if ((type === "org.choutes.menu" || type === "org.kde.plasma.kickoff") && menu === null)
                menu = widgets[w];
            else if (type === "org.choutes.search")
                search.push(widgets[w]);
            else if (type === "org.kde.plasma.systemtray" && tray === null)
                tray = widgets[w];
            else if (type === "org.choutes.quicksettings")
                quick = true;
            else if (type === "org.kde.plasma.digitalclock" && clock === null)
                clock = widgets[w];
            else if (type === "org.kde.plasma.notifications")
                bells.push(widgets[w]);
            else if (type === "org.choutes.clock")
                ourClock = true;
            else if (type === "org.choutes.start")
                starts.push(widgets[w]);
        }
        // One start menu on a bar: a second one (left by an earlier update) goes.
        for (var x = 1; x < starts.length; x++) {
            print("ChoutesOS: second start menu " + starts[x].id + " taken off bar " + panel.id);
            starts[x].remove();
        }
        if (hasClock && clock !== null && !ourClock) {
            var clockIndex = clock.index;
            var newClock = panel.addWidget("org.choutes.clock");
            clock.remove();
            for (var b = 0; b < bells.length; b++)
                bells[b].remove();
            newClock.index = clockIndex;
            print("ChoutesOS: clock and notifications are now the ChoutesOS clock " + newClock.id + " on bar " + panel.id);
        }
        if (hasStart && menu !== null && starts.length > 0) {
            // The bar already has the start menu: the old menu and search bar only go.
            for (var o = 0; o < search.length; o++)
                search[o].remove();
            menu.remove();
            print("ChoutesOS: old menu " + menu.id + " taken off bar " + panel.id + ", which has the start menu");
        } else if (hasStart && menu !== null) {
            var index = menu.index, shortcut = menu.globalShortcut, oldId = menu.id;
            var start = panel.addWidget("org.choutes.start");
            for (var s = 0; s < search.length; s++)
                search[s].remove();
            menu.remove();
            start.index = index;
            if (shortcut)
                start.globalShortcut = shortcut;
            print("ChoutesOS: menu " + oldId + " is now the ChoutesOS start menu " + start.id + " on bar " + panel.id);
        }
        if (hasQuick && tray !== null && !quick) {
            var trayIndex = tray.index;
            var pill = panel.addWidget("org.choutes.quicksettings");
            pill.index = trayIndex;
            choutesTrayDrop(tray, choutesTrayShellItems);
            print("ChoutesOS: quick settings " + pill.id + " before the tray on bar " + panel.id);
        }
    }
}

// The widgets of the ChoutesOS taskbar; a bar with any other widget is the user's and stays.
var choutesTaskbarWidgets = ["org.kde.plasma.kickoff", "org.choutes.menu", "org.choutes.search",
    "org.choutes.start", "org.choutes.quicksettings", "org.choutes.clock",
    "org.kde.plasma.icontasks", "org.kde.plasma.taskmanager", "org.kde.plasma.systemtray",
    "org.kde.plasma.digitalclock", "org.kde.plasma.showdesktop", "org.choutes.power",
    "org.kde.plasma.notifications", "org.kde.plasma.marginsseparator", "org.kde.plasma.panelspacer"];

function choutesOursOnly(panel) {
    var widgets = panel.widgets();
    if (widgets.length === 0)
        return false;
    for (var w = 0; w < widgets.length; w++) {
        if (choutesTaskbarWidgets.indexOf(widgets[w].type) < 0)
            return false;
    }
    return true;
}

// 0.21.1 (2026.12.25): the bar of the taskbar with the tray and the clock (any style) ends with the
// notifications (the bell, with the number of new ones) instead of Show Desktop and the power
// button; sleep, restart and shut down are in the menu. The clock gets its new look. Every bar of
// the ChoutesOS taskbar moves out of the way of a window that covers it (a maximised window
// covers the whole screen) and comes back when the pointer touches the edge of the screen under
// it, only that bar. Bars with widgets the user added stay as they are.
function choutesRightBar(panel) {
    if (!choutesOursOnly(panel))
        return false;
    var widgets = panel.widgets(), bell = false, tray = false;
    for (var w = 0; w < widgets.length; w++) {
        var type = widgets[w].type;
        if (type === "org.kde.plasma.digitalclock") {
            choutesClockLook(widgets[w]);
            tray = true;
        } else if (type === "org.kde.plasma.systemtray") {
            choutesTrayNoBell(widgets[w]);
            tray = true;
        } else if (type === "org.kde.plasma.notifications" || type === "org.choutes.clock") {
            bell = true;
        } else if (type === "org.choutes.search") {
            choutesSearchShortcut(widgets[w]);
        }
    }
    if (tray) {
        for (var d = 0; d < widgets.length; d++) {
            if (widgets[d].type === "org.kde.plasma.showdesktop" || widgets[d].type === "org.choutes.power")
                widgets[d].remove();
        }
        if (!bell)
            panel.addWidget("org.kde.plasma.notifications");
    }
    panel.hiding = choutesHiding();
    panel.opacity = choutesOpacity();
    print("ChoutesOS: bar " + panel.id + " updated (hiding " + panel.hiding + ")");
    return true;
}

// ChoutesOS has no Edit Mode: the desktop and the taskbar change only in ChoutesOS Settings.
// Every panel, every widget on it and every widget on the desktop is locked: no "Show Panel
// Configuration", "Add or Manage Widgets", "Configure ..." or "Remove" (/etc/xdg/kdeglobals keeps
// the settings of locked widgets closed). The right-click menus of the desktop and of the panels
// lose their Edit Mode, widget, panel and "Desktop and Wallpaper" entries. They are written into
// Plasma's own copy of its layout file, so they hold at once, also right after the layout is made
// again (a new account, a new look in Settings). A script that adds a widget to a panel later
// sets that panel's locked to false first; the taskbar styles make new panels.
function choutesMenuOff(plugins, type, defaults, entries) {
    var group = ConfigFile(plugins, type);
    // Once the group has a value, Plasma no longer uses its own defaults for these menus.
    for (var key in defaults) {
        if (String(group.readEntry(key)) === "")
            group.writeEntry(key, defaults[key]);
    }
    if (String(group.readEntry("RightButton;NoModifier")) !== "org.kde.contextmenu")
        return;
    var menu = ConfigFile(group, "RightButton;NoModifier");
    for (var i = 0; i < entries.length; i++)
        menu.writeEntry(entries[i], false);
}

// The right-click menus of the desktop and the taskbar without Edit Mode, Add Widgets and panel
// settings. Plasma reads them when it makes a desktop or a taskbar, so a layout calls this first,
// before it makes any (layout.js), and every lock calls it again.
function choutesMenusOff() {
    var plugins = ConfigFile("plasma-org.kde.plasma.desktop-appletsrc", "ActionPlugins");
    choutesMenuOff(plugins, "0", {"RightButton;NoModifier": "org.kde.contextmenu", "MiddleButton;NoModifier": "org.kde.paste"},
                   ["desktop edit mode", "edit mode", "add widgets", "_add panel", "manage activities", "remove", "configure"]);
    choutesMenuOff(plugins, "1", {"RightButton;NoModifier": "org.kde.contextmenu"},
                   ["add widgets", "configure", "remove"]);
}

function choutesLock() {
    var bars = panels();
    for (var p = 0; p < bars.length; p++) {
        var widgets = bars[p].widgets();
        for (var w = 0; w < widgets.length; w++)
            widgets[w].locked = true;
        bars[p].locked = true;
    }
    var desks = desktops();
    for (var d = 0; d < desks.length; d++) {
        var items = desks[d].widgets();
        for (var i = 0; i < items.length; i++)
            items[i].locked = true;
    }
    choutesMenusOff();
    // The menus above are read when Plasma starts. A layout made while Plasma runs (a new look in
    // Settings) keeps its menus until then, so the whole desktop is locked as well: a locked desktop
    // has no "Enter Edit Mode", and no "Desktop and Wallpaper" (allow_configure_when_locked=false).
    try {
        locked = true;
    } catch (error) {
        print("ChoutesOS: lock " + error);
    }
}
