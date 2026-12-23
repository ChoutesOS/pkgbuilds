// ChoutesOS 1.2.0: runs once for every user (also for new users, after the scripts of 1.0.0 and
// 1.1.0), when Plasma starts after the update. The lyrics line on the desktop has no pane behind
// it: the words stand on the wallpaper, with their soft shadow.
// A user who wants the pane can turn it on again in the settings of the widget.

var LYRICS = "com.github.ocelotshark.spotifylyrics";

var count = 0;
var all = desktops();
for (var d = 0; d < all.length; d++) {
    var widgets = all[d].widgets(LYRICS);
    for (var w = 0; w < widgets.length; w++) {
        widgets[w].currentConfigGroup = ["General"];
        if (String(widgets[w].readConfig("transparentBackground", false)) === "false") {
            widgets[w].writeConfig("transparentBackground", true);
            count++;
        }
        widgets[w].reloadConfig();
    }
}
print("ChoutesOS music widgets 1.2.0: " + count + " lyrics lines without a pane");
