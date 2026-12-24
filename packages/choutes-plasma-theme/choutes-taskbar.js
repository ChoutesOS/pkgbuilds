// The ChoutesOS taskbar (choutes-plasma-theme 0.19.6, menu 0.21.1): three round glass bars along the bottom
// of the screen, each as long as what it holds. On the left the menu and the search bar, in the
// middle the pinned and open apps, on the right the tray (with the battery), the clock and Show
// Desktop.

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
    if (hiding)
        bar.hiding = hiding;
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
    if (tray !== null)
        right.addWidget("org.kde.plasma.systemtray");
    if (clock !== null) {
        var time = right.addWidget("org.kde.plasma.digitalclock");
        choutesCopyConfig(clock, time, "Appearance", ["showDate", "dateDisplayFormat", "dateFormat",
            "customDateFormat", "use24hFormat", "showSeconds", "displayTimezoneFormat", "showLocalTimezone",
            "selectedTimeZones", "lastSelectedTimezone", "wheelChangesTimezone", "firstDayOfWeek",
            "autoFontAndSize", "fontFamily", "boldText", "italicText", "fontSize", "fontWeight"]);
    }
    if (desktop !== null)
        right.addWidget("org.kde.plasma.showdesktop");
    right.addWidget("org.choutes.power");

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


// 0.21.1: the power button (org.choutes.power) at the end of the right bar of the taskbar, the bar
// with the tray and the clock. A bar that already has one, or has widgets the user added, stays.
function choutesPowerButton(panel) {
    if ((panel.location !== "bottom" && panel.location !== "top") || panel.lengthMode !== "fit"
            || panel.alignment !== "right")
        return false;
    var widgets = panel.widgets(), tray = false;
    var ours = ["org.kde.plasma.systemtray", "org.kde.plasma.digitalclock", "org.kde.plasma.showdesktop",
                "org.kde.plasma.marginsseparator", "org.kde.plasma.panelspacer"];
    for (var w = 0; w < widgets.length; w++) {
        var type = widgets[w].type;
        if (type === "org.choutes.power" || ours.indexOf(type) < 0)
            return false;
        if (type === "org.kde.plasma.systemtray" || type === "org.kde.plasma.digitalclock")
            tray = true;
    }
    if (!tray)
        return false;
    panel.addWidget("org.choutes.power");
    print("ChoutesOS: power button on bar " + panel.id);
    return true;
}
