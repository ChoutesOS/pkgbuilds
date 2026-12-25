// ChoutesOS 1.3.0: runs once for every user (after the scripts of 1.0.0, 1.1.0 and 1.2.0), when
// Plasma starts after the update. The lyrics line on the desktop moves to exactly the middle of
// the screen, as wide as the screen allows, for every screen size the desktop has a place saved
// for. The size of its words follows the screen too (the lyrics widget itself, since 1.3.0).

var LYRICS = "com.github.ocelotshark.spotifylyrics";

// ChoutesOS 1.3.0: the lyrics line sits exactly in the middle of the screen, as wide as the
// screen allows: beside the music player card when there is room, above it on smaller screens.
// W x H is the screen, availH the height above the bottom panels.
function choutesLyricsPlace(W, H, availH) {
    var s = Math.min(1.5, Math.max(0.6, H / 1080));
    var vizTop = availH - Math.round(25 * s) - Math.round(224 * s);
    var cardX = W - 17 - 421, cardY = vizTop - 25 - 165;
    var h = Math.round(90 * s);
    var half = Math.min(Math.round(W * 0.3), Math.floor(cardX - 24 - W / 2));
    var y = vizTop - Math.round(30 * s) - h;
    if (half < Math.round(W * 0.2)) {   // no room beside the card: above it
        half = Math.round(W * 0.3);
        y = cardY - Math.round(16 * s) - h;
    }
    return { x: Math.round(W / 2) - half, y: Math.max(0, y), w: 2 * half, h: h };
}

// Height of the panels at the bottom of the screen; the desktop widgets sit above them.
function bottomPanels(screen, height) {
    var used = 0;
    var all = panels();
    for (var i = 0; i < all.length; i++) {
        var p = all[i];
        if (p.screen !== screen || p.location !== "bottom" || p.hiding !== "none")
            continue;
        used = Math.max(used, p.height + (p.floating ? 8 : 0));
    }
    return Math.min(used, Math.round(height / 4));
}

var moved = 0;
var all = desktops();
for (var d = 0; d < all.length; d++) {
    var desktop = all[d];
    var widgets = desktop.widgets(LYRICS);
    if (widgets.length === 0)
        continue;
    var screen = desktop.screen < 0 ? 0 : desktop.screen;
    var ids = {};
    for (var w = 0; w < widgets.length; w++)
        ids[String(widgets[w].id)] = true;
    desktop.currentConfigGroup = [];
    var keys = desktop.configKeys;
    for (var k = 0; k < keys.length; k++) {
        var size = /^ItemGeometries-(\d+)x(\d+)$/.exec(keys[k]);
        if (!size)
            continue;
        var W = parseInt(size[1], 10), H = parseInt(size[2], 10);
        var g = choutesLyricsPlace(W, H, H - bottomPanels(screen, H));
        var entries = String(desktop.readConfig(keys[k], "") || "").split(";");
        var changed = false;
        for (var e = 0; e < entries.length; e++) {
            var m = /^Applet-(\d+):[^,]*,[^,]*,[^,]*,[^,]*,(.*)$/.exec(entries[e]);
            if (m && ids[m[1]]) {
                entries[e] = "Applet-" + m[1] + ":" + g.x + "," + g.y + "," + g.w + "," + g.h + "," + m[2];
                changed = true;
            }
        }
        if (changed) {
            desktop.writeConfig(keys[k], entries.join(";"));
            moved++;
        }
    }
    desktop.reloadConfig();
}
print("ChoutesOS music widgets 1.3.0: lyrics line placed in the middle for " + moved + " screen sizes");
