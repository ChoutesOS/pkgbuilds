// The ChoutesOS taskbar (choutes-plasma-theme 0.19.6): the menu and the search bar on the left,
// the pinned and open apps in the middle, the tray (with the battery) and the clock on the
// right. A taskbar that is not the ChoutesOS one (no menu or no task manager, or spacers the
// user added) stays as it is.
function choutesTaskbar(panel) {
    var widgets = panel.widgets();
    var menu = null, tasks = null, search = null, spacers = 0;
    for (var w = 0; w < widgets.length; w++) {
        var type = widgets[w].type;
        if (type === "org.kde.plasma.kickoff" && menu === null)
            menu = widgets[w];
        else if ((type === "org.kde.plasma.icontasks" || type === "org.kde.plasma.taskmanager") && tasks === null)
            tasks = widgets[w];
        else if (type === "org.choutes.search")
            search = widgets[w];
        else if (type === "org.kde.plasma.panelspacer")
            spacers++;
    }
    if (menu === null || tasks === null || search !== null || spacers > 0)
        return;

    search = panel.addWidget("org.choutes.search");
    var before = panel.addWidget("org.kde.plasma.panelspacer");
    var after = panel.addWidget("org.kde.plasma.panelspacer");
    // The task manager no longer fills the taskbar, so the two spacers keep it in the middle.
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("fill", "false");

    // The order: menu, search, spacer, apps, spacer, then everything else as it was.
    panel.currentConfigGroup = ["General"];
    var saved = String(panel.readConfig("AppletOrder", "")).split(";");
    var ids = [];
    for (var s = 0; s < saved.length; s++) {
        if (saved[s] !== "")
            ids.push(parseInt(saved[s], 10));
    }
    widgets = panel.widgets();
    for (var n = 0; n < widgets.length; n++) {
        if (ids.indexOf(widgets[n].id) < 0)
            ids.push(widgets[n].id);
    }
    var first = [menu.id, search.id, before.id, tasks.id, after.id];
    var order = first.slice();
    for (var i = 0; i < ids.length; i++) {
        if (first.indexOf(ids[i]) < 0)
            order.push(ids[i]);
    }
    panel.writeConfig("AppletOrder", order.join(";"));
    menu.index = 0;     // the panel takes the order above
    print("ChoutesOS: taskbar " + order.join(";"));
}
