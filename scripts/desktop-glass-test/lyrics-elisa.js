// Test only: on ChoutesOS the lyrics line follows Spotify, which cannot play in the VM; here it
// follows Elisa, which plays the test song.
var ds = desktops();
for (var d = 0; d < ds.length; d++) {
    var ws = ds[d].widgets("com.github.ocelotshark.spotifylyrics");
    for (var i = 0; i < ws.length; i++) {
        ws[i].currentConfigGroup = ["General"];
        ws[i].writeConfig("playerIdentity", "Elisa");
        print("lyrics widget " + ws[i].id + " follows Elisa");
    }
}
