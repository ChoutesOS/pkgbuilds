// ChoutesOS: runs once for every user (also for new users), when Plasma starts after
// choutes-music-widgets is installed. It puts the three ChoutesOS music widgets on the desktop
// of the main screen: the audio visualizer along the bottom, the lyrics line in the middle and
// the music player card on the right, with the ChoutesOS settings for each.
//
// The widgets show only while music plays and hide while a video plays (see
// ChoutesMusicGate.qml). Users can remove them like any other widget; this script runs only
// once, so a removed widget never comes back. Desktops that already have one of these widgets
// are left as they are.

var VISUALIZER = "luisbocanegra.audio.visualizer";
var LYRICS = "com.github.ocelotshark.spotifylyrics";
var PLAYER = "com.mcc45tr.musicplayer";

var visualizerSettings = {
    // Visualizer
    visualizerStyle: 0, circleMode: false, circleModeSize: 0.5, circleModeFill: false,
    orientation: 1, centeredBars: false, waveSimulateWaveform: false, roundedBars: true,
    barWidth: 2, barGap: 5, blockHeight: 2, blockSpacing: 2,
    barColors: JSON.stringify({
        enabled: false, lightness: 0.5, saturation: 0.5, alpha: 1,
        systemColor: "highlightColor", systemColorSet: "Window", custom: "#013eff",
        list: ["#ED8796", "#A6DA95", "#EED49F", "#8AADF4", "#F5BDE6", "#8BD5CA", "#f5a97f"],
        reverseList: false, followColor: 0, saturationEnabled: false, lightnessEnabled: false,
        sourceType: 7, smoothGradient: true, colorsOrientation: 1,
        image: { source: "", fillMode: 2 }, hueStart: 0, hueEnd: 360
    }),
    // CAVA
    framerate: 60, autoSensitivity: 1, sensitivityEnabled: false, sensitivity: 100,
    lowerCutoffFreq: 50, higherCutoffFreq: 10000, cavaSleepTimer: 5,
    pauseOnFullScreenWindow: true, pauseOnMaximizedWindow: false,
    sampleRate: 44100, sampleBits: 16, inputChannels: 2, autoconnect: 2,
    active: false, remix: true, virtual: true,
    outputChannels: "mono", monoOption: "average", reverse: false,
    // General
    hideWhenIdle: true, idleTimer: 5, desktopWidgetBg: 4,   // 4: transparent with shadow
    hideToolTip: true, disableLeftClick: true, debugMode: false
};

var lyricsSettings = {
    playerIdentity: "", volumeStep: 2,
    lyricsPosition: "left", lyricsWidth: 600, lyricsGap: 0,
    infoPosition: "left", infoWidth: 400, infoGap: 42, infoAlignment: "auto",
    infoVerticalAlignment: "center", infoOverflow: "scroll",
    showLyrics: true, useBackupSource: true, showUnsyncedLyrics: true, showLyricsStatus: true,
    highlightCurrentLine: true, lyricsEffect: "karaoke", lyricsEffectIntensity: 100,
    currentLineOffset: 0, lyricsOffsetMs: 200,
    lyricsAlignment: "center", lyricsFontFamily: "Noto Sans CJK JP Medium", lyricsFontSize: 33,
    lyricsColorMode: "album", lyricsBrightness: 5, lyricsOpacity: 90,
    lyricsInactiveColorMode: "auto", lyricsInactiveOpacity: 0,
    showTitle: false, titleFontSize: 36, titleColorMode: "theme", titleBrightness: 0,
    titleOpacity: 100, titleEffect: "gradient",
    showArtist: false, artistFontSize: 20, artistColorMode: "theme", artistBrightness: 0,
    artistOpacity: 85, artistEffect: "none", infoEffectIntensity: 50,
    showAlbumCover: false, artCornerRadius: 10, showProgressBar: true, showHoverControls: true,
    artBorderEffect: "none", artBorderPlacement: "outer", artBorderReactive: true,
    artBorderWidth: 4, artBorderSpeed: 310, artBorderIntensity: 100, artBorderColorMode: "album",
    fetchAlbumCoverHttps: false,
    transparentBackground: true, wallpaperBlur: "off", wallpaperBlurStrength: 52,
    wallpaperBlurTint: 100, wallpaperBlurTintColor: "#ffffff", wallpaperBlurSoftness: 50,
    wallpaperBlurPadding: 22,
    textShadowLyrics: false, textShadowTitle: false, textShadowArtist: false,
    textShadowColorMode: "album", textShadowOpacity: 100, textShadowBlur: 15,
    textShadowDistance: 6, textShadowAngle: 60
};

var playerGeneral = { preferredPlayer: "", showPlayerBadge: false };
var playerAppearance = {
    edgeMargin: 10, backgroundOpacity: 1.0,
    showPanelControls: true, panelLayoutMode: 0, panelAutoButtonSize: true, panelButtonSize: 32,
    panelScrollingText: true, panelDynamicWidth: true, panelMaxWidth: 350, panelScrollingSpeed: 0,
    panelShowTitle: true, panelShowArtist: true, panelAutoFontSize: true, panelFontSize: 12,
    popupLayoutMode: 0, showSeekButtons: true, showShuffleButton: false, showLoopButton: false
};

function write(applet, group, settings) {
    applet.currentConfigGroup = group;
    for (var key in settings)
        applet.writeConfig(key, settings[key]);
}

function hasMusicWidget(desktop) {
    return desktop.widgets(VISUALIZER).length + desktop.widgets(LYRICS).length
        + desktop.widgets(PLAYER).length > 0;
}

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

var all = desktopsForActivity(currentActivity());
var desktop = null;
for (var d = 0; d < all.length; d++) {
    if (all[d].screen === 0) { desktop = all[d]; break; }
}
if (desktop === null && all.length > 0)
    desktop = all[0];

// The ChoutesOS desktop is locked (no Edit Mode); Plasma adds widgets only while it is unlocked,
// so it is unlocked for this script and locked again at the end, as it was.
var wasLocked = false;
try {
    wasLocked = locked;
    locked = false;
} catch (error) {
    print("ChoutesOS: " + error);
}

// Settings > Personalization > Desktop turns the music widgets on or off (kdeglobals [ChoutesOS]
// MusicWidgets, on when not set; /usr/lib/choutes/music-widgets).
// /usr/lib/choutes/music-widgets passes the setting as it is now (musicOnNow); Plasma's own copy
// of kdeglobals is the one from when it started.
var musicOn = true;
if (typeof musicOnNow !== "undefined") {
    musicOn = musicOnNow !== "off";
} else {
    try {
        musicOn = String(ConfigFile("kdeglobals", "ChoutesOS").readEntry("MusicWidgets", "true")).toLowerCase() !== "false";
    } catch (error) {
        print("ChoutesOS: " + error);
    }
}

if (musicOn && desktop !== null && !hasMusicWidget(desktop)) {
    var screen = desktop.screen < 0 ? 0 : desktop.screen;
    var geometry = screenGeometry(screen);
    var W = Math.round(geometry.width);
    var H = Math.round(geometry.height);
    var s = Math.min(1.5, Math.max(0.6, H / 1080));
    var availH = H - bottomPanels(screen, H);

    // The ChoutesOS places on a 1920x1080 screen, kept the same distance from the bottom and
    // from the right on other screens.
    var vizH = Math.round(224 * s);
    var vizTop = availH - Math.round(25 * s) - vizH;
    var viz = { x: 0, y: vizTop, w: W, h: vizH };
    var card = { w: 421, h: 165 };
    card.x = W - 17 - card.w;
    card.y = vizTop - 25 - card.h;
    var lyr = choutesLyricsPlace(W, H, availH);

    var placed = [];
    function isWidget(applet) {
        return applet && typeof applet.id === "number";
    }
    function add(type, g) {
        // With a place, Plasma can add the widget only once the desktop is shown; when this
        // script runs at login it is not shown yet, so add it without a place and write the
        // place below.
        var applet = desktop.addWidget(type, g.x, g.y, g.w, g.h);
        if (!isWidget(applet))
            applet = desktop.addWidget(type);
        if (!isWidget(applet)) {
            print("ChoutesOS: could not add " + type);
            return null;
        }
        placed.push("Applet-" + applet.id + ":" + g.x + "," + g.y + "," + g.w + "," + g.h + ",0;");
        return applet;
    }

    var v = add(VISUALIZER, viz);
    if (v)
        write(v, ["General"], visualizerSettings);
    var l = add(LYRICS, lyr);
    if (l)
        write(l, ["General"], lyricsSettings);
    var c = add(PLAYER, card);
    if (c) {
        write(c, ["General"], playerGeneral);
        write(c, ["Appearance"], playerAppearance);
    }

    // Plasma reads the place of each widget on the desktop from these entries when the
    // desktop is shown (the desktop is not shown yet while this script runs at login).
    if (placed.length > 0) {
        desktop.currentConfigGroup = [];
        var keys = ["ItemGeometries-" + W + "x" + H, "ItemGeometriesHorizontal"];
        for (var k = 0; k < keys.length; k++) {
            var saved = String(desktop.readConfig(keys[k], "") || "");
            if (saved !== "" && saved.charAt(saved.length - 1) !== ";")
                saved += ";";
            desktop.writeConfig(keys[k], saved + placed.join(""));
        }
        desktop.reloadConfig();
    }
}

try {
    if (wasLocked)
        locked = true;
} catch (error) {
    print("ChoutesOS: " + error);
}
