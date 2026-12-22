// ChoutesOS 1.1.0: runs once for every user (also for new users, after
// choutes-music-widgets-1.0.0.js), when Plasma starts after the update. It gives the ChoutesOS
// music widgets on every desktop the look of the ChoutesOS desktop (rust-glass): visualizer bars
// in the ChoutesOS purple, the lyrics line on a glass pane with a soft shadow, the music player
// card on a glass pane with round buttons.
//
// A setting changes only while it still has the value ChoutesOS 1.0.0 gave it, so what a user
// changed in the settings of a widget stays as it is.

var VISUALIZER = "luisbocanegra.audio.visualizer";
var LYRICS = "com.github.ocelotshark.spotifylyrics";
var PLAYER = "com.mcc45tr.musicplayer";

var oldBarColors = JSON.stringify({
    enabled: false, lightness: 0.5, saturation: 0.5, alpha: 1,
    systemColor: "highlightColor", systemColorSet: "Window", custom: "#013eff",
    list: ["#ED8796", "#A6DA95", "#EED49F", "#8AADF4", "#F5BDE6", "#8BD5CA", "#f5a97f"],
    reverseList: false, followColor: 0, saturationEnabled: false, lightnessEnabled: false,
    sourceType: 7, smoothGradient: true, colorsOrientation: 1,
    image: { source: "", fillMode: 2 }, hueStart: 0, hueEnd: 360
});
// From light lavender at the top of a bar to ChoutesOS purple at its foot.
var newBarColors = JSON.stringify({
    enabled: false, lightness: 0.5, saturation: 0.5, alpha: 0.9,
    systemColor: "highlightColor", systemColorSet: "Window", custom: "#9660f8",
    list: ["#efe6ff", "#c4a2ff", "#9660f8"],
    reverseList: false, followColor: 0, saturationEnabled: false, lightnessEnabled: false,
    sourceType: 2, smoothGradient: true, colorsOrientation: 1,
    image: { source: "", fillMode: 2 }, hueStart: 0, hueEnd: 360
});

// [group, key, value of ChoutesOS 1.0.0 (or of the widget), new value]
var changes = {};
changes[VISUALIZER] = [
    ["General", "barColors", oldBarColors, newBarColors],
    ["General", "barWidth", 2, 4],
    ["General", "barGap", 5, 3]
];
changes[LYRICS] = [
    ["General", "transparentBackground", true, false],
    ["General", "lyricsFontSize", 33, 26],
    ["General", "textShadowLyrics", false, true],
    ["General", "textShadowDistance", 6, 2],
    ["General", "textShadowBlur", 15, 20],
    ["General", "textShadowOpacity", 100, 55]
];
changes[PLAYER] = [
    ["Appearance", "edgeMargin", 10, 4],
    ["Appearance", "widgetRadius", 20, 14]
];

function same(a, b) {
    return String(a) === String(b);
}

var count = 0;
var all = desktops();
for (var d = 0; d < all.length; d++) {
    for (var type in changes) {
        var widgets = all[d].widgets(type);
        for (var w = 0; w < widgets.length; w++) {
            var list = changes[type];
            for (var i = 0; i < list.length; i++) {
                widgets[w].currentConfigGroup = [list[i][0]];
                if (same(widgets[w].readConfig(list[i][1], list[i][2]), list[i][2])) {
                    widgets[w].writeConfig(list[i][1], list[i][3]);
                    count++;
                }
            }
            widgets[w].reloadConfig();
        }
    }
}
print("ChoutesOS music widgets 1.1.0: " + count + " settings changed");
