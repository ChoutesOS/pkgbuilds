#!/usr/bin/env python3
"""ChoutesOS changes to the three music widgets.

Each widget gets ChoutesMusicGate.qml and is shown on the desktop only while
music plays, and is hidden completely while a video plays. In edit mode the
widgets stay visible, so they can be moved or removed as usual.

ChoutesOS 1.1.0 also gives them the look of the ChoutesOS desktop (rust-glass): the lyrics
music player card sits on the same glass pane as the clock and weather widget, shows the
album art blurred behind it and has round buttons, and the lyrics line shows only while the
song has lyrics. Since 1.2.0 the lyrics line has no pane (choutes-music-widgets-1.2.0.js);
a user who turns the pane on in its settings gets the glass pane. The visualizer colours are set by
choutes-music-widgets.js.

Every change must match the upstream file exactly; if it does not, the build
stops, so a new upstream version is never packaged half changed.
"""
import pathlib
import shutil
import sys

gate = pathlib.Path(sys.argv[1])
srcdir = pathlib.Path(sys.argv[2])


def edit(path, old, new):
    text = path.read_text(encoding="utf-8")
    if text.count(old) != 1:
        sys.exit(f"choutes-patch-widgets: text not found once in {path}:\n{old}")
    path.write_text(text.replace(old, new), encoding="utf-8")


SHOW = """
    // ChoutesOS: shown only while music plays, hidden while a video plays.
    readonly property bool choutesEditMode: Plasmoid.containment.corona?.editMode ?? false
    readonly property bool choutesShown: choutesEditMode || (choutesGate.shown{extra})
    opacity: (choutesShown || {panel}) ? 1 : 0
    enabled: choutesShown || {panel}
    Behavior on opacity {{ NumberAnimation {{ duration: 400; easing.type: Easing.InOutQuad }} }}
    ChoutesMusicGate {{
        id: choutesGate
        musicPlayer: {player}
    }}
"""

# Spotify Lyrics
ui = srcdir / "plasmoid-spotify-lyrics/src/contents/ui"
shutil.copy(gate, ui / "ChoutesMusicGate.qml")
edit(ui / "main.qml",
     "    Plasmoid.status: player.ready ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus\n",
     SHOW.format(panel="inPanel", player="cfg.playerIdentity || \"\"", extra=" && lyricsView.lines.length > 0")
     + "    Plasmoid.status: player.ready && choutesShown ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus\n")
# The glass pane of the ChoutesOS Plasma style, only while the lyrics show.
edit(ui / "main.qml",
     "    Plasmoid.backgroundHints: cfg.transparentBackground\n",
     "    Plasmoid.backgroundHints: cfg.transparentBackground || !(choutesShown || inPanel)\n")

# 1.3.0: on the desktop the words of the lyrics line follow the screen: the chosen size is for a
# 1080p screen, smaller on smaller screens and bigger on bigger ones.
edit(ui / "main.qml", "import QtQuick.Layouts\n", "import QtQuick.Layouts\nimport QtQuick.Window\n")
edit(ui / "main.qml",
     "        font.pixelSize: cfg.lyricsFontSize\n",
     "        font.pixelSize: widget.inPanel ? cfg.lyricsFontSize\n"
     "            : Math.round(cfg.lyricsFontSize * Math.min(1.5, Math.max(0.6, (Screen.height || 1080) / 1080)))\n")

# Plasma Audio Visualizer
ui = srcdir / "plasma-audio-visualizer/package/contents/ui"
shutil.copy(gate, ui / "ChoutesMusicGate.qml")
with open(ui / "qmldir", "a", encoding="utf-8") as f:
    f.write("ChoutesMusicGate 1.0 ChoutesMusicGate.qml\n")
main = ui / "main.qml"
edit(main,
     "    Plasmoid.backgroundHints: editMode ? PlasmaCore.Types.StandardBackground : plasmoid.configuration.desktopWidgetBg\n",
     "    Plasmoid.backgroundHints: editMode ? PlasmaCore.Types.StandardBackground : (choutesShown ? plasmoid.configuration.desktopWidgetBg : PlasmaCore.Types.NoBackground)\n")
edit(main,
     "    Plasmoid.status: PlasmaCore.Types.ActiveStatus\n",
     SHOW.format(panel="!onDesktop", player="\"\"", extra="")
     + "    Plasmoid.status: PlasmaCore.Types.ActiveStatus\n")
# The widget hides itself when cava is idle; also hide it when no music plays.
edit(main,
     "            Plasmoid.status = (hideWhenIdle && cava.idle || !cava.running) && !Plasmoid.expanded && !editMode && !cava.hasError ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus;\n",
     "            Plasmoid.status = (hideWhenIdle && cava.idle || !cava.running || !choutesGate.shown) && !Plasmoid.expanded && !editMode && !cava.hasError ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus;\n")
# No need to read the sound while a video plays and the widget is hidden.
edit(main,
     "    onPauseByWindowChanged: {\n",
     "    Connections {\n"
     "        target: choutesGate\n"
     "        function onShownChanged() {\n"
     "            main.updateStatus();\n"
     "        }\n"
     "        function onVideoPlayingChanged() {\n"
     "            if (Plasmoid.configuration._stopCava || main.pauseByWindow) {\n"
     "                return;\n"
     "            }\n"
     "            if (choutesGate.videoPlaying) {\n"
     "                cava.stop();\n"
     "            } else {\n"
     "                cava.start();\n"
     "            }\n"
     "        }\n"
     "    }\n\n"
     "    onPauseByWindowChanged: {\n")
edit(main,
     "        if (pauseByWindow) {\n            cava.stop();\n",
     "        if (pauseByWindow || choutesGate.videoPlaying) {\n            cava.stop();\n")

# MMusic Player
ui = srcdir / "kde-plasma6-widgets/music-player/contents/ui"
shutil.copy(gate, ui / "ChoutesMusicGate.qml")
main = ui / "main.qml"
# On the desktop the card is a ChoutesOS glass pane (while it shows), with the album art
# blurred behind the controls; in a panel it stays as it is.
edit(main,
     "    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground\n",
     "    Plasmoid.backgroundHints: choutesShown && !isInPanel ? PlasmaCore.Types.DefaultBackground : PlasmaCore.Types.NoBackground\n"
     + SHOW.format(panel="isInPanel", player="preferredPlayer", extra=""))
edit(main, "import QtQuick\n", "import QtQuick\nimport QtQuick.Effects\n")
edit(main,
     "            color: root.isInPanel ? \"transparent\" : Kirigami.Theme.backgroundColor\n",
     "            color: \"transparent\"\n")
edit(main,
     "            // Lazy Loader for Mode Components\n",
     """            // ChoutesOS: the album art, blurred and dimmed, behind the controls.
            Item {
                anchors.fill: parent
                visible: !root.isInPanel && root.hasArt
                Image {
                    id: choutesArt
                    anchors.fill: parent
                    source: root.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                }
                Rectangle {
                    id: choutesArtMask
                    anchors.fill: parent
                    radius: mainRect.radius
                    visible: false
                    layer.enabled: true
                }
                MultiEffect {
                    anchors.fill: parent
                    source: choutesArt
                    blurEnabled: true
                    blur: 1.0
                    blurMax: 48
                    saturation: 0.25
                    brightness: Kirigami.Theme.backgroundColor.hslLightness < 0.5 ? -0.25 : 0.25
                    maskEnabled: true
                    maskSource: choutesArtMask
                    opacity: 0.5
                }
            }

            // Lazy Loader for Mode Components
""")
# Round, lighter buttons, like the buttons of the ChoutesOS glass.
button = ui / "components/MediaControlButton.qml"
edit(button,
     "    property color bgColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25)\n",
     "    property color bgColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)\n")
edit(button, "        radius: 5\n", "        radius: Math.min(width, height) / 2\n")
# The card itself uses the row of three buttons; the same look there.
row = ui / "components/MediaControlRow.qml"
edit(row,
     "    property color bgColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25)\n",
     "    property color bgColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)\n")
text = row.read_text(encoding="utf-8")
if text.count("            radius: 5\n") != 3:
    sys.exit(f"choutes-patch-widgets: three buttons not found in {row}")
row.write_text(text.replace("            radius: 5\n", "            radius: height / 2\n"), encoding="utf-8")
