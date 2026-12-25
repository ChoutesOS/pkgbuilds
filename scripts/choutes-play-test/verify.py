#!/usr/bin/python3
"""Checks, as the user, what the move from Faugus Launcher to Choutes Play left.
Usage: verify.py flatpak|native"""
import json
import sys
from pathlib import Path

import vdf

layout = sys.argv[1]
home = Path.home()
errors = []


def check(ok, what):
    print(("ok    " if ok else "FAIL  ") + what)
    if not ok:
        errors.append(what)


data = home / ".local/share/choutes-play"
games = {g["gameid"]: g for g in json.loads((data / "games.json").read_text())}
check(set(games) == {"hollow-test", "custom-path", "hidden-game"}, f"all 3 games are in Choutes Play ({sorted(games)})")
check(games["hollow-test"]["prefix"] == f"{home}/ChoutesPlay/hollow-test", "the prefix in ~/Faugus now is in ~/ChoutesPlay")
check(games["hollow-test"]["path"].startswith(f"{home}/ChoutesPlay/hollow-test/drive_c/"), "the game file path follows the prefix")
check(games["custom-path"]["prefix"] == f"{home}/MyGames/CustomPrefix", "a prefix the user chose stays where it is")
check(games["custom-path"]["path"] == f"{home}/MyGames/Custom/Custom.exe", "a game file the user chose stays where it is")
check(games["custom-path"]["runner"] == "GE-Proton Latest", "a runner the user chose for a game stays")
check(games["hidden-game"].get("hidden") is True, "the hidden game stays hidden")
check(games["hollow-test"]["cover"] == str(data / "covers/hollow-test.png") and Path(games["hollow-test"]["cover"]).is_file(),
      "the cover moved and its path follows")
check((home / "ChoutesPlay/hollow-test/drive_c/Games/Hollow/Hollow.exe").is_file(), "the game files are in ~/ChoutesPlay")
check((home / "ChoutesPlay/hollow-test/dosdevices/c:").is_symlink(), "the links inside the prefix are kept")
check((home / "MyGames/CustomPrefix/system.reg").is_file(), "the prefix the user chose is untouched")
check(not (home / "Faugus").exists(), "~/Faugus is gone")

cfg = json.loads((home / ".config/choutes-play/config.json").read_text())
check(cfg["default-prefix"] == f"{home}/ChoutesPlay", f"default prefix folder is ~/ChoutesPlay ({cfg['default-prefix']})")
check(cfg["default-runner"] == "Choutes Proton", f"default runner is Choutes Proton ({cfg['default-runner']})")

old = [home / ".var/app/io.github.Faugus.faugus-launcher/config/faugus-launcher",
       home / ".var/app/io.github.Faugus.faugus-launcher/data/faugus-launcher",
       home / ".config/faugus-launcher", home / ".local/share/faugus-launcher"]
check(not any(p.exists() for p in old), "the Faugus Launcher settings folders are gone")

apps = home / ".local/share/applications"
menu = apps / "hollow-test.desktop"
check(menu.is_file(), "the menu shortcut is there under its Choutes Play name")
check(not (apps / "io.github.Faugus.faugus-launcher.hollow-test.desktop").exists(), "the old Flatpak menu shortcut name is gone")
for path in (menu, home / "Desktop/hollow-test.desktop"):
    text = path.read_text()
    check("Exec=/usr/bin/choutes-play --game hollow-test" in text, f"{path.name} in {path.parent.name} starts Choutes Play")
    check(f"Icon={data}/icons/hollow-test.png" in text, f"{path.name} in {path.parent.name} has the moved icon")
    check(f"Path={home}/ChoutesPlay/hollow-test/drive_c/Games/Hollow" in text, f"{path.name} in {path.parent.name} has the moved folder")
    check("faugus" not in text.lower(), f"{path.name} in {path.parent.name} names Faugus no more")

with open(home / ".local/share/Steam/userdata/12345/config/shortcuts.vdf", "rb") as f:
    sc = vdf.binary_load(f)["shortcuts"]
check(sc["0"]["Exe"] == '"/usr/bin/choutes-play"' and sc["0"]["LaunchOptions"] == "--game hollow-test",
      f"the Steam shortcut starts Choutes Play ({sc['0']['Exe']} {sc['0']['LaunchOptions']})")
check(sc["0"]["StartDir"] == f'"{home}/ChoutesPlay/hollow-test/drive_c/Games/Hollow"', "the Steam shortcut has the moved folder")
check(sc["1"]["Exe"] == '"/usr/bin/other"', "other Steam shortcuts are untouched")
check((home / ".local/state/choutes-play/migrated-from-faugus").read_text().strip() == "done", "the move is marked done")

# Choutes Play resolves the default runner to Choutes Proton.
from choutes_play.core import resolve_game_runner, resolve_protonpath
runner = resolve_game_runner("Default")
check(runner == "Choutes Proton", f"a game on Default runs with {runner}")
path = resolve_protonpath(runner)
check(path.rstrip("/") == "/usr/share/steam/compatibilitytools.d/choutes-proton", f"Choutes Proton is {path}")
sys.exit(1 if errors else 0)
