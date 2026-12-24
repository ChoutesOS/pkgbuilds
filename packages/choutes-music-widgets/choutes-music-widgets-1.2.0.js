// ChoutesOS 1.2.0: runs once for every user (also for new users, after the scripts of 1.0.0 and
// 1.1.0), when Plasma starts after the update.
// - The lyrics line on the desktop has no pane behind it: the words stand on the wallpaper,
//   with their soft shadow. A user who wants the pane can turn it on again in its settings.
// - The lyrics line and the music player card follow the music that plays (Spotify first, then
//   any music player or music site in a web browser), not only the Spotify app. Only the
//   ChoutesOS setting is changed; a player a user chose stays.

var LYRICS = "com.github.ocelotshark.spotifylyrics";
var PLAYER = "com.mcc45tr.musicplayer";

var panes = 0;
var follow = 0;
var all = desktops();
for (var d = 0; d < all.length; d++) {
    var widgets = all[d].widgets(LYRICS);
    for (var w = 0; w < widgets.length; w++) {
        widgets[w].currentConfigGroup = ["General"];
        if (String(widgets[w].readConfig("transparentBackground", false)) === "false") {
            widgets[w].writeConfig("transparentBackground", true);
            panes++;
        }
        var who = String(widgets[w].readConfig("playerIdentity", "Spotify"));
        if (who === "Spotify" || who === "") {
            widgets[w].writeConfig("playerIdentity", "");
            follow++;
        }
        widgets[w].reloadConfig();
    }
    var cards = all[d].widgets(PLAYER);
    for (var c = 0; c < cards.length; c++) {
        cards[c].currentConfigGroup = ["General"];
        if (String(cards[c].readConfig("preferredPlayer", "")) === "spotify") {
            cards[c].writeConfig("preferredPlayer", "");
            follow++;
        }
        cards[c].reloadConfig();
    }
}
print("ChoutesOS music widgets 1.2.0: " + panes + " lyrics lines without a pane, "
      + follow + " widgets follow the music that plays");
