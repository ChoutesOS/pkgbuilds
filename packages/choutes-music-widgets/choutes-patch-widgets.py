#!/usr/bin/env python3
"""ChoutesOS changes to the three music widgets.

Each widget gets ChoutesMusicGate.qml and is shown on the desktop only while
music plays, and is hidden completely while a video plays. In edit mode the
widgets stay visible, so they can be moved or removed as usual.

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
    readonly property bool choutesShown: choutesEditMode || choutesGate.shown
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
     SHOW.format(panel="inPanel", player="cfg.playerIdentity || \"\"")
     + "    Plasmoid.status: player.ready && choutesShown ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus\n")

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
     SHOW.format(panel="!onDesktop", player="\"\"")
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
edit(ui / "main.qml",
     "    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground\n",
     "    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground\n"
     + SHOW.format(panel="isInPanel", player="preferredPlayer"))
