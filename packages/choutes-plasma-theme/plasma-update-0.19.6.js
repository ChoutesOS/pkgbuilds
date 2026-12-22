
// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.19.6. The ChoutesOS bottom panel becomes the taskbar of two glass
// islands (above); the pinned applications and the menu favourites of the user are kept. A
// bottom panel that the user changed (it has a widget that the ChoutesOS panel never had) is
// left as it is, and so are panels on the other edges. Every desktop gets the clock and
// weather widget.

var known = ["org.kde.plasma.kickoff", "org.kde.plasma.kicker", "org.kde.plasma.kickerdash",
             "org.kde.plasma.icontasks", "org.kde.plasma.taskmanager", "org.kde.plasma.systemtray",
             "org.kde.plasma.digitalclock", "org.kde.plasma.showdesktop", "org.kde.plasma.marginsseparator",
             "org.kde.plasma.panelspacer", "org.kde.plasma.notifications"];

function choutesPanel(bar) {
    if (bar.location !== "bottom")
        return false;
    var widgets = bar.widgets();
    for (var w = 0; w < widgets.length; w++) {
        if (known.indexOf(String(widgets[w].type)) < 0)
            return false;
    }
    return true;
}

var bars = panels();
var screens = {};
for (var p = 0; p < bars.length; p++) {
    var bar = bars[p];
    if (!choutesPanel(bar))
        continue;
    var screen = bar.screen;
    if (!(screen in screens))
        screens[screen] = { launchers: "", favourites: "", remove: [] };
    var widgets = bar.widgets();
    for (var w = 0; w < widgets.length; w++) {
        var widget = widgets[w];
        if (widget.type === "org.kde.plasma.icontasks" || widget.type === "org.kde.plasma.taskmanager") {
            widget.currentConfigGroup = ["General"];
            var launchers = String(widget.readConfig("launchers", ""));
            if (launchers !== "" && screens[screen].launchers === "")
                screens[screen].launchers = launchers;
        }
        if (widget.type === "org.kde.plasma.kickoff") {
            widget.currentConfigGroup = ["General"];
            var favourites = String(widget.readConfig("favorites", ""));
            if (favourites !== "" && screens[screen].favourites === "")
                screens[screen].favourites = favourites;
        }
    }
    screens[screen].remove.push(bar);
}

for (var s in screens) {
    var item = screens[s];
    for (var r = 0; r < item.remove.length; r++)
        item.remove[r].remove();
    choutesTaskbar(Number(s), item.launchers !== "" ? item.launchers : choutesDefaultLaunchers(), item.favourites);
}

var all = desktops();
for (var d = 0; d < all.length; d++)
    choutesWeather(all[d]);
