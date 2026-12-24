// ChoutesOS: decides when a music widget on the desktop is shown.
//
// The widget is shown only while music plays, in a music player or on a music
// site in a web browser (Spotify, YouTube Music and the like), and is hidden
// completely as soon as a video plays (a video site or a video player that
// reports itself through MPRIS). When the music stops or pauses, the widget
// stays for a few seconds and then fades out.
//
// The Plasma desktop does not hide a widget whose status is Hidden, so the
// widget itself uses "shown" for its opacity and for taking mouse clicks.
import QtQuick
import org.kde.plasma.private.mpris as Mpris

Item {
    id: gate

    // Part of the player's name or desktop file that counts as music,
    // for example "spotify". Empty: any player that is not a video player.
    property string musicPlayer: ""
    // How long the widget stays after the music stops or pauses.
    property int holdMs: 5000

    readonly property bool shown: _open
    readonly property bool musicPlaying: _music
    readonly property bool videoPlaying: _video

    property bool _music: false
    property bool _video: false
    property bool _open: false

    visible: false
    width: 0
    height: 0

    readonly property var _videoPlayers: [
        "firefox", "mozilla", "chromium", "chrome", "brave", "vivaldi", "msedge",
        "microsoft edge", "opera", "zen", "librewolf", "floorp", "waterfox",
        "helium", "ladybird", "tor browser", "torbrowser", "falkon", "epiphany", "web browser", "konqueror", "qutebrowser",
        "mpv", "vlc", "haruna", "celluloid", "totem", "showtime", "smplayer",
        "dragon", "kodi", "jellyfin", "plex htpc", "plex media player", "plex desktop", "tv.plex.plexdesktop", "stremio", "freetube", "clapper",
        "parole", "kaffeine", "mplayer", "io.github.celluloid_player",
        "org.gnome.totem", "org.kde.haruna", "org.videolan.vlc"
    ]

    function _isVideo(name) {
        for (let i = 0; i < _videoPlayers.length; i++) {
            if (name.indexOf(_videoPlayers[i]) !== -1) {
                return true;
            }
        }
        return false;
    }

    // Music sites played in a web browser (Spotify, YouTube Music, SoundCloud, Deezer, Tidal and
    // others) give the song an album or a cover from the music service; video sites do not.
    readonly property var _musicCovers: ["scdn.co", "spotifycdn", "googleusercontent.com", "sndcdn.com",
        "dzcdn.net", "tidal.com", "mzstatic.com", "bandcamp"]

    function _isWebMusic(p) {
        if (String(p.album || "").trim().length > 0) {
            return true;
        }
        const art = String(p.artUrl || "").toLowerCase();
        for (let i = 0; i < _musicCovers.length; i++) {
            if (art.indexOf(_musicCovers[i]) !== -1) {
                return true;
            }
        }
        return false;
    }

    // The music service a browser plays, so "spotify" also matches Spotify in a browser.
    function _webService(p) {
        const art = String(p.artUrl || "").toLowerCase();
        return (art.indexOf("scdn.co") !== -1 || art.indexOf("spotifycdn") !== -1) ? " spotify" : "";
    }

    function scan() {
        let music = false;
        let video = false;
        const wanted = musicPlayer.trim().toLowerCase();
        for (let i = 0; i < model.rowCount(); i++) {
            const p = model.data(model.index(i, 0), Qt.UserRole + 1);
            if (!p || p.playbackStatus !== Mpris.PlaybackStatus.Playing) {
                continue;
            }
            let name = (String(p.identity || "") + " " + String(p.desktopEntry || "")).toLowerCase();
            if (_isVideo(name)) {
                if (!_isWebMusic(p)) {
                    video = true;
                    continue;
                }
                name += _webService(p);
            }
            if (wanted.length === 0 || name.indexOf(wanted) !== -1) {
                music = true;
            }
        }
        _music = music;
        _video = video;
        if (video) {
            hold.stop();
            _open = false;
        } else if (music) {
            hold.stop();
            _open = true;
        } else if (_open && !hold.running) {
            hold.restart();
        }
    }

    Mpris.Mpris2Model {
        id: model
        onRowsInserted: Qt.callLater(gate.scan)
        onRowsRemoved: Qt.callLater(gate.scan)
        onDataChanged: Qt.callLater(gate.scan)
    }

    // Playback changes do not always reach the model as a change signal,
    // so look again every second. This only reads a few properties.
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: gate.scan()
    }

    Timer {
        id: hold
        interval: gate.holdMs
        onTriggered: {
            if (!gate._music) {
                gate._open = false;
            }
        }
    }
}
