// SPDX-License-Identifier: GPL-2.0-or-later
// The taskbar styles of ChoutesOS (choutes-plasma-theme 0.22.0), run by choutes-taskbar-style
// after choutes-taskbar.js. The ChoutesOS taskbar of every screen is taken down and made again in
// the chosen style. The favourites of the menu (and their order), the pinned apps, the clock
// settings and the menu shortcut stay. Panels with widgets the user added stay as they are.
//
//   islands  three round glass bars: Start and search, apps, tray and clock (Default)
//   bar      one glass bar along the whole bottom: Start and search, apps, tray and clock
//            (Full Bar; "classic" and "seven" of earlier releases are this one now)
//   dock     a thin bar along the top and a floating dock of apps at the bottom
//   side     one bar along the left side of the screen

choutesMenusOff();   // before the bars are made: Plasma reads their menus then
choutesUnlock();     // the bars are made again: the desktop may be locked

var choutesStyleWidgets = ["org.choutes.menu", "org.kde.plasma.kickoff", "org.choutes.search",
    "org.choutes.start", "org.choutes.quicksettings", "org.choutes.clock",
    "org.kde.plasma.icontasks", "org.kde.plasma.taskmanager", "org.kde.plasma.systemtray",
    "org.kde.plasma.digitalclock", "org.kde.plasma.showdesktop", "org.choutes.power",
    "org.kde.plasma.notifications", "org.kde.plasma.panelspacer", "org.kde.plasma.marginsseparator", "org.kde.plasma.appmenu"];
var choutesClockKeys = ["showDate", "dateDisplayFormat", "dateFormat", "customDateFormat", "use24hFormat",
    "showSeconds", "displayTimezoneFormat", "showLocalTimezone", "selectedTimeZones", "lastSelectedTimezone",
    "wheelChangesTimezone", "firstDayOfWeek", "autoFontAndSize", "fontFamily", "boldText", "italicText",
    "fontSize", "fontWeight"];

// Reads one setting of a widget, or "" when it has none.
function choutesStyleRead(widget, group, key) {
    widget.currentConfigGroup = [group];
    var value = widget.readConfig(key, "");
    return value === undefined || value === null ? "" : String(value);
}

// Takes down the ChoutesOS taskbar of every screen and returns what stays: the screens it was
// on, the menu (its settings, favourites and shortcut), the pinned apps and the clock settings.
function choutesStyleTakeDown() {
    var saved = { screens: [], menu: null, kickoffId: "", shortcut: "", launchers: "", clock: null, found: false };
    var bars = panels();
    for (var p = 0; p < bars.length; p++) {
        var bar = bars[p], widgets = bar.widgets(), ours = widgets.length > 0;
        for (var w = 0; w < widgets.length; w++) {
            if (choutesStyleWidgets.indexOf(widgets[w].type) < 0)
                ours = false;
        }
        if (!ours)
            continue;
        for (var v = 0; v < widgets.length; v++) {
            var widget = widgets[v], type = widget.type;
            if ((type === "org.choutes.menu" || type === "org.kde.plasma.kickoff") && saved.menu === null) {
                saved.menu = {};
                for (var k = 0; k < choutesMenuKeys.length; k++)
                    saved.menu[choutesMenuKeys[k]] = choutesStyleRead(widget, "General", choutesMenuKeys[k]);
                saved.kickoffId = type === "org.kde.plasma.kickoff" ? String(widget.id)
                    : (choutesStyleRead(widget, "General", "choutesKickoffId") || String(widget.id));
                saved.shortcut = widget.globalShortcut || "";
            } else if (type === "org.choutes.start" && !saved.shortcut) {
                saved.shortcut = widget.globalShortcut || "";
            } else if ((type === "org.kde.plasma.icontasks" || type === "org.kde.plasma.taskmanager") && !saved.launchers) {
                saved.launchers = choutesStyleRead(widget, "General", "launchers");
            } else if (type === "org.kde.plasma.digitalclock" && saved.clock === null) {
                saved.clock = {};
                for (var c = 0; c < choutesClockKeys.length; c++)
                    saved.clock[choutesClockKeys[c]] = choutesStyleRead(widget, "Appearance", choutesClockKeys[c]);
            }
        }
        if (saved.screens.indexOf(bar.screen) < 0)
            saved.screens.push(bar.screen);
        saved.found = true;
        bar.remove();
    }
    if (saved.screens.length === 0)
        saved.screens.push(0);
    return saved;
}

function choutesStyleMenu(bar, saved, searchField) {
    var menu = bar.addWidget("org.choutes.menu");
    menu.currentConfigGroup = ["General"];
    if (saved.menu !== null) {
        for (var key in saved.menu) {
            if (saved.menu[key] !== "")
                menu.writeConfig(key, saved.menu[key]);
        }
    }
    if (saved.kickoffId)
        menu.writeConfig("choutesKickoffId", saved.kickoffId);
    menu.writeConfig("choutesSearchField", searchField ? "true" : "false");
    var icon = String(saved.menu !== null ? saved.menu.icon : "");
    if (icon === "" || icon === "undefined" || icon.indexOf("start-here") === 0)
        menu.writeConfig("icon", choutesMenuIcon);
    if (saved.shortcut && !choutesStyleShortcutSet) {
        menu.globalShortcut = saved.shortcut;
        choutesStyleShortcutSet = true;
    }
    return menu;
}
var choutesStyleShortcutSet = false;

function choutesStyleApps(bar, saved, fill) {
    var tasks = bar.addWidget("org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    if (saved.launchers)
        tasks.writeConfig("launchers", saved.launchers);
    tasks.writeConfig("fill", fill ? "true" : "false");
    return tasks;
}

// With choutes-shell the ChoutesOS widgets go on the bars straight away, in their order (the tray,
// the quick settings, then the clock with the notifications), as in layout.js: swapped in later,
// the clock landed before the tray.
function choutesStyleShell() {
    var known = typeof knownWidgetTypes !== "undefined" ? knownWidgetTypes : [];
    return known.indexOf("org.choutes.start") >= 0 && known.indexOf("org.choutes.quicksettings") >= 0
        && known.indexOf("org.choutes.clock") >= 0;
}

// The tray, without its own bell: the bell of the taskbar sits after the clock.
function choutesStyleTray(bar) {
    var tray = bar.addWidget("org.kde.plasma.systemtray");
    choutesTrayNoBell(tray);
    if (choutesStyleShell()) {
        bar.addWidget("org.choutes.quicksettings");
        try {
            choutesTrayDrop(tray, choutesTrayShellItems);
        } catch (error) {
            print("ChoutesOS: tray " + error);
        }
    }
}

// The notifications (the bell), when the clock does not have them.
function choutesStyleBell(bar) {
    if (!choutesStyleShell())
        bar.addWidget("org.kde.plasma.notifications");
}

function choutesStyleClock(bar, saved) {
    if (choutesStyleShell())
        return bar.addWidget("org.choutes.clock");
    var clock = bar.addWidget("org.kde.plasma.digitalclock");
    clock.currentConfigGroup = ["Appearance"];
    if (saved.clock !== null) {
        for (var key in saved.clock) {
            if (saved.clock[key] !== "")
                clock.writeConfig(key, saved.clock[key]);
        }
    }
    choutesClockLook(clock);
    return clock;
}

// A bar that runs the whole length of one side of the screen.
function choutesStyleLongBar(location, screen, height, floating) {
    var bar = new Panel;
    if (screen >= 0)
        bar.screen = screen;
    bar.location = location;
    bar.floating = floating;
    bar.lengthMode = "fill";
    bar.alignment = "center";
    bar.height = height > 0 ? height : choutesBarHeight(bar);
    bar.hiding = choutesHiding();
    bar.opacity = choutesOpacity();
    return bar;
}

// The search bar of the taskbar (every style has it: the menu has no search field of its own).
function choutesStyleSearch(bar) {
    choutesSearchShortcut(bar.addWidget("org.choutes.search"));
}

function choutesStyleBuild(style, saved, screen) {
    if (style === "bar" || style === "classic" || style === "seven") {
        var bar = choutesStyleLongBar("bottom", screen, 0, false);
        choutesStyleMenu(bar, saved, false);
        choutesStyleSearch(bar);
        choutesStyleApps(bar, saved, true);
        choutesStyleTray(bar);
        choutesStyleClock(bar, saved);
        choutesStyleBell(bar);
    } else if (style === "dock") {
        var top = choutesStyleLongBar("top", screen, 30, false);
        choutesStyleMenu(top, saved, false);
        choutesStyleSearch(top);
        top.addWidget("org.kde.plasma.panelspacer");
        choutesStyleTray(top);
        var clock = choutesStyleClock(top, saved);
        clock.currentConfigGroup = ["Appearance"];
        clock.writeConfig("dateDisplayFormat", "BesideTime");
        choutesStyleBell(top);
        var dock = choutesBar("center", "bottom", screen, 56);
        choutesStyleApps(dock, saved, false);
        dock.hiding = choutesHiding();
        dock.opacity = choutesOpacity();
    } else if (style === "side") {
        var side = choutesStyleLongBar("left", screen, 56, false);
        choutesStyleMenu(side, saved, false);
        choutesStyleSearch(side);
        choutesStyleApps(side, saved, false);
        side.addWidget("org.kde.plasma.panelspacer");
        choutesStyleTray(side);
        choutesStyleClock(side, saved);
        choutesStyleBell(side);
    } else {
        var left = choutesBar("left", "bottom", screen);
        choutesStyleMenu(left, saved, false);
        choutesStyleSearch(left);
        var middle = choutesBar("center", "bottom", left.screen, left.height);
        choutesStyleApps(middle, saved, false);
        var right = choutesBar("right", "bottom", left.screen, left.height);
        choutesStyleTray(right);
        choutesStyleClock(right, saved);
        choutesStyleBell(right);
    }
}

function choutesStyle(style) {
    choutesStyleShortcutSet = false;
    var saved = choutesStyleTakeDown();
    for (var s = 0; s < saved.screens.length; s++)
        choutesStyleBuild(style, saved, saved.screens[s]);
    choutesShell();
    choutesLock();
    print("ChoutesOS: taskbar style " + style + " on " + saved.screens.length + " screen(s)"
          + (saved.found ? "" : " (no ChoutesOS taskbar was found, a new one was made)"));
}
