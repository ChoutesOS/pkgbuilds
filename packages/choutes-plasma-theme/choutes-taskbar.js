// The ChoutesOS taskbar (choutes-plasma-theme 0.19.6, menu 0.21.1): three round glass bars along the bottom
// of the screen, each as long as what it holds. On the left the menu and the search bar, in the
// middle the pinned and open apps, on the right the tray (with the battery), the clock and the
// notifications. The bars move out of the way of a window that covers them, and come back when
// the pointer touches the bottom of the screen under one of them.

// The height of the bars follows the size of the screen (in logical pixels, after scaling), so
// that they are never too large on small screens and laptops: 40 up to 800 pixels high, 42 up to
// 1080 (1080p, and 1440p scaled by 1.25 or more), 44 up to 1440, and 48 above.
function choutesBarHeight(panel) {
    var screenHeight = 1080;
    try {
        screenHeight = screenGeometry(panel.screen).height;
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    return screenHeight <= 800 ? 40 : screenHeight <= 1080 ? 42 : screenHeight <= 1440 ? 44 : 48;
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
    // Out of the way of a window that covers the bar; back when the pointer touches the edge.
    bar.hiding = hiding && hiding !== "none" ? hiding : "dodgewindows";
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

// The widgets of the ChoutesOS taskbar; a bar with any other widget is the user's and stays.
var choutesTaskbarWidgets = ["org.kde.plasma.kickoff", "org.choutes.menu", "org.choutes.search",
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
        } else if (type === "org.kde.plasma.notifications") {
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
    if (panel.hiding === "none")
        panel.hiding = "dodgewindows";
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
    var plugins = ConfigFile("plasma-org.kde.plasma.desktop-appletsrc", "ActionPlugins");
    choutesMenuOff(plugins, "0", {"RightButton;NoModifier": "org.kde.contextmenu", "MiddleButton;NoModifier": "org.kde.paste"},
                   ["desktop edit mode", "edit mode", "add widgets", "_add panel", "manage activities", "remove", "configure"]);
    choutesMenuOff(plugins, "1", {"RightButton;NoModifier": "org.kde.contextmenu"},
                   ["add widgets", "configure", "remove"]);
}
