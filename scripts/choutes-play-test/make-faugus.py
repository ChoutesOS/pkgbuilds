#!/usr/bin/python3
"""Makes a Faugus Launcher install the way Faugus Launcher 2.7.2 itself writes it, with its own
code (run with PYTHONPATH on its source): settings, three games (one in the default prefix
folder ~/Faugus, one with a prefix the user chose, one hidden), covers and icons, desktop and
menu shortcuts, and a Steam shortcut. With FLATPAK_ID set it is the Flatpak layout.
Usage: make-faugus.py"""
import os
from pathlib import Path

from faugus.config_manager import ConfigManager
from faugus.core import save_json_file
from faugus.launcher import Game
from faugus.path_manager import (APP_DIR, COVERS_DIR, DESKTOP_DIR, GAMES_JSON, ICONS_DIR, IS_FLATPAK,
                                 PREFIXES_DIR, appmenu_shortcut_path)
from faugus.utils import build_desktop_file_content, game_to_save_dict
import vdf

home = Path.home()
ConfigManager()   # writes config.json with Faugus Launcher's defaults
os.makedirs(COVERS_DIR, exist_ok=True)
os.makedirs(ICONS_DIR, exist_ok=True)


def game(gameid, title, exe, prefix, runner, hidden=False):
    Path(exe).parent.mkdir(parents=True, exist_ok=True)
    Path(exe).write_bytes(b"MZ" + os.urandom(4096))
    drive = Path(prefix) / "drive_c" / "users" / "steamuser"
    drive.mkdir(parents=True, exist_ok=True)
    (drive / "save.dat").write_bytes(os.urandom(2048))
    (Path(prefix) / "dosdevices").mkdir(exist_ok=True)
    link = Path(prefix) / "dosdevices" / "c:"
    if not link.is_symlink():
        link.symlink_to("../drive_c")
    (Path(prefix) / "system.reg").write_text("WINE REGISTRY Version 2\n")
    cover = f"{COVERS_DIR}/{gameid}.png"
    icon = f"{ICONS_DIR}/{gameid}.png"
    Path(cover).write_bytes(Path("/tmp/cover.png").read_bytes())
    Path(icon).write_bytes(Path("/tmp/icon.png").read_bytes())
    return Game(gameid, title, exe, prefix, "", "", False, False, False, runner, False, "", "", "", "",
                cover, False, "", "", "", "", "", 3600, hidden, False, False, icon)


games = [
    game("hollow-test", "Hollow Test", f"{PREFIXES_DIR}/hollow-test/drive_c/Games/Hollow/Hollow.exe",
         f"{PREFIXES_DIR}/hollow-test", "Default"),
    game("custom-path", "Custom Path Game", str(home / "MyGames/Custom/Custom.exe"),
         str(home / "MyGames/CustomPrefix"), "GE-Proton Latest"),
    game("hidden-game", "Hidden Game", f"{PREFIXES_DIR}/hidden-game/drive_c/Hidden/Hidden.exe",
         f"{PREFIXES_DIR}/hidden-game", "Default", hidden=True),
]
save_json_file([game_to_save_dict(g) for g in games], GAMES_JSON)

# Desktop and menu shortcuts of the first game, as Faugus Launcher writes them.
g = games[0]
content = build_desktop_file_content(g.title, f"--game {g.gameid}", f"{ICONS_DIR}/{g.gameid}.png",
                                     os.path.dirname(g.path))
for path in (f"{DESKTOP_DIR}/{g.gameid}.desktop", appmenu_shortcut_path(g.gameid)):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Path(path).write_text(content)
    os.chmod(path, 0o755)

# A Steam shortcut of the first game, as add_steam_shortcut writes it.
if IS_FLATPAK:
    exe, opts = '"flatpak"', f"run --command=/app/bin/faugus-launcher io.github.Faugus.faugus-launcher --game {g.gameid}"
else:
    exe, opts = '"/usr/bin/faugus-launcher"', f"--game {g.gameid}"
shortcuts = home / ".local/share/Steam/userdata/12345/config/shortcuts.vdf"
shortcuts.parent.mkdir(parents=True, exist_ok=True)
with open(shortcuts, "wb") as f:
    vdf.binary_dump({"shortcuts": {"0": {"appid": -123456, "AppName": g.title, "Exe": exe,
                                         "StartDir": f'"{os.path.dirname(g.path)}"',
                                         "icon": f"{ICONS_DIR}/{g.gameid}.png", "LaunchOptions": opts},
                                   "1": {"appid": -654321, "AppName": "Other", "Exe": '"/usr/bin/other"',
                                         "StartDir": '"/usr/bin"', "LaunchOptions": ""}}}, f)
print("made", GAMES_JSON, "and", PREFIXES_DIR)
