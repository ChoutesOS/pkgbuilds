// ChoutesOS: takes the music widgets off every desktop (Settings turned them off).
var choutesMusicTypes = ["luisbocanegra.audio.visualizer", "com.github.ocelotshark.spotifylyrics", "com.mcc45tr.musicplayer"];
var choutesWasLocked = false;
try {
    choutesWasLocked = locked;
    locked = false;
} catch (error) {
    print("ChoutesOS: " + error);
}
var choutesDesktops = desktops();
for (var i = 0; i < choutesDesktops.length; i++) {
    for (var t = 0; t < choutesMusicTypes.length; t++) {
        var found = choutesDesktops[i].widgets(choutesMusicTypes[t]);
        for (var w = 0; w < found.length; w++)
            found[w].remove();
    }
}
try {
    if (choutesWasLocked)
        locked = true;
} catch (error) {
    print("ChoutesOS: " + error);
}
