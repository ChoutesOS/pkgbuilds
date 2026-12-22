// Test only: on ChoutesOS the lyrics line and the music player card follow Spotify, which cannot
// play in the VM; here they follow Elisa, which plays the test song.
var ds = desktops();
for (var d = 0; d < ds.length; d++) {
    var ws = ds[d].widgets("com.github.ocelotshark.spotifylyrics");
    for (var i = 0; i < ws.length; i++) {
        ws[i].currentConfigGroup = ["General"];
        ws[i].writeConfig("playerIdentity", "Elisa");
        print("lyrics widget " + ws[i].id + " follows Elisa");
    }
    var ps = ds[d].widgets("com.mcc45tr.musicplayer");
    for (var j = 0; j < ps.length; j++) {
        ps[j].currentConfigGroup = ["General"];
        ps[j].writeConfig("preferredPlayer", "elisa");
        print("player card " + ps[j].id + " follows Elisa");
    }
}
