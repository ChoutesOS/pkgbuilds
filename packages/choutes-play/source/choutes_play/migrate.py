#!/usr/bin/python3
"""Move an existing Faugus Launcher install into Choutes Play.

Runs once per user (at login and before Choutes Play starts). Nothing is
deleted before its copy is in place and checked: folders are renamed when
they sit on the same filesystem, and copied, compared and only then removed
when they do not. Paths the user chose outside the old Faugus folders are
left as they are.
"""

import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

OLD_ID = "io.github.Faugus.faugus-launcher"
OLD = "faugus-launcher"
NEW = "choutes-play"
NEW_BIN = "/usr/bin/choutes-play"
MARKER_NAME = "migrated-from-faugus"


def xdg(var, default):
    return Path(os.environ.get(var) or Path.home() / default)


HOME = Path.home()
NEW_CONFIG = xdg("XDG_CONFIG_HOME", ".config") / NEW
NEW_DATA = xdg("XDG_DATA_HOME", ".local/share") / NEW
NEW_STATE = xdg("XDG_STATE_HOME", ".local/state") / NEW
MARKER = NEW_STATE / MARKER_NAME
FLATPAK_ROOT = HOME / ".var/app" / OLD_ID
OLD_PREFIXES = HOME / "Faugus"
NEW_PREFIXES = HOME / "ChoutesPlay"


def log(msg):
    print(f"choutes-play-migrate: {msg}", flush=True)


def old_sources():
    """(old_dir, new_dir) pairs that exist, flatpak install first."""
    pairs = [
        (FLATPAK_ROOT / "config" / OLD, NEW_CONFIG),
        (FLATPAK_ROOT / "data" / OLD, NEW_DATA),
        (FLATPAK_ROOT / ".local/state" / OLD, NEW_STATE),
        (xdg("XDG_CONFIG_HOME", ".config") / OLD, NEW_CONFIG),
        (xdg("XDG_DATA_HOME", ".local/share") / OLD, NEW_DATA),
        (xdg("XDG_STATE_HOME", ".local/state") / OLD, NEW_STATE),
    ]
    return [(o, n) for o, n in pairs if o.is_dir()]


def game_ids(data_dir):
    try:
        with open(data_dir / "games.json", encoding="utf-8") as f:
            return {g.get("gameid") for g in json.load(f) if isinstance(g, dict)}
    except (OSError, ValueError, TypeError):
        return set()


def tree_listing(root):
    """Every entry under root: type, size or link target. Links are not followed."""
    out = {}
    for dirpath, dirnames, filenames in os.walk(root):
        for name in dirnames + filenames:
            path = os.path.join(dirpath, name)
            st = os.lstat(path)
            rel = os.path.relpath(path, root)
            if os.path.islink(path):
                out[rel] = ("link", os.readlink(path))
            elif os.path.isdir(path):
                out[rel] = ("dir",)
            else:
                out[rel] = ("file", st.st_size)
    return out


def trees_equal(a, b):
    return tree_listing(a) == tree_listing(b)


def move_tree(src, dst):
    """Move src to dst (dst must not exist). Copy and compare first if needed."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    try:
        os.rename(src, dst)
        return
    except OSError as e:
        if e.errno != 18:  # EXDEV: other filesystem
            raise
    tmp = dst.with_name(dst.name + ".migrating")
    shutil.rmtree(tmp, ignore_errors=True)
    shutil.copytree(src, tmp, symlinks=True)
    if not trees_equal(src, tmp):
        shutil.rmtree(tmp, ignore_errors=True)
        raise OSError(f"copy of {src} does not match, original kept")
    os.rename(tmp, dst)
    shutil.rmtree(src)


def merge_games(old_file, new_file):
    """Add every game of old_file that new_file lacks (by gameid)."""
    with open(old_file, encoding="utf-8") as f:
        old = json.load(f)
    with open(new_file, encoding="utf-8") as f:
        new = json.load(f)
    have = {g.get("gameid") for g in new if isinstance(g, dict)}
    new += [g for g in old if isinstance(g, dict) and g.get("gameid") not in have]
    write_json(new_file, new)


def merge_tree(src, dst):
    """Copy into an existing dst what it lacks; games.json is merged."""
    for item in src.iterdir():
        target = dst / item.name
        if item.name == "games.json" and target.exists():
            merge_games(item, target)
        elif not target.exists() and not target.is_symlink():
            move_tree(item, target)
        elif item.is_dir() and target.is_dir():
            merge_tree(item, target)


def write_json(path, data):
    tmp = Path(str(path) + ".tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=4, ensure_ascii=False)
    os.replace(tmp, path)


def path_map(moved_prefix_children):
    """Old path prefix -> new one, longest first."""
    m = [
        (FLATPAK_ROOT / "config" / OLD, NEW_CONFIG),
        (FLATPAK_ROOT / "data" / OLD, NEW_DATA),
        (FLATPAK_ROOT / ".local/state" / OLD, NEW_STATE),
        (xdg("XDG_CONFIG_HOME", ".config") / OLD, NEW_CONFIG),
        (xdg("XDG_DATA_HOME", ".local/share") / OLD, NEW_DATA),
        (xdg("XDG_STATE_HOME", ".local/state") / OLD, NEW_STATE),
    ] + moved_prefix_children
    pairs = []
    for old, new in m:
        pairs.append((str(old), str(new)))
        try:
            pairs.append(("~/" + str(old.relative_to(HOME)), str(new)))
        except ValueError:
            pass
    return sorted(pairs, key=lambda p: -len(p[0]))


def rewrite_path(value, pairs):
    for old, new in pairs:
        if value == old or value.startswith(old + "/"):
            return new + value[len(old):]
    return value


def rewrite_json(obj, pairs):
    if isinstance(obj, str):
        return rewrite_path(obj, pairs)
    if isinstance(obj, list):
        return [rewrite_json(v, pairs) for v in obj]
    if isinstance(obj, dict):
        return {k: rewrite_json(v, pairs) for k, v in obj.items()}
    return obj


def rewrite_json_files(pairs):
    for base in (NEW_CONFIG, NEW_DATA, NEW_STATE):
        if not base.is_dir():
            continue
        for path in base.glob("*.json"):
            try:
                with open(path, encoding="utf-8") as f:
                    data = json.load(f)
            except (OSError, ValueError):
                continue
            new = rewrite_json(data, pairs)
            if path.name == "config.json" and isinstance(new, dict):
                # Only the old default changes; a runner the user picked stays.
                if new.get("default-runner", "").strip('"') in ("Proton-CachyOS Latest", "Proton-CachyOS (System)", ""):
                    new["default-runner"] = "Choutes Proton"
                new.pop("show-donate", None)
                new.pop("donate-last", None)
                new["whats-new-enabled"] = "False"
            if new != data:
                write_json(path, new)


def move_prefixes():
    """~/Faugus -> ~/ChoutesPlay. Returns old->new pairs for path rewriting."""
    if not OLD_PREFIXES.is_dir() or OLD_PREFIXES.is_symlink():
        return []
    if not NEW_PREFIXES.exists():
        move_tree(OLD_PREFIXES, NEW_PREFIXES)
        return [(OLD_PREFIXES, NEW_PREFIXES)]
    pairs = []
    for item in sorted(OLD_PREFIXES.iterdir()):
        target = NEW_PREFIXES / item.name
        if target.exists() or target.is_symlink():
            target = NEW_PREFIXES / (item.name + ".from-faugus")
            n = 2
            while target.exists():
                target = NEW_PREFIXES / f"{item.name}.from-faugus-{n}"
                n += 1
        move_tree(item, target)
        pairs.append((item, target))
    OLD_PREFIXES.rmdir()
    return pairs


EXEC_RE = re.compile(
    r"(?:flatpak(?:-spawn --host flatpak)? run (?:--command=\S+ )?" + re.escape(OLD_ID)
    + r"(?: -m faugus\.launcher)?|\S*/python3? -m faugus\.launcher|\S*" + re.escape(OLD) + r")(?=\s|$)"
)


def rewrite_desktop_files(pairs):
    dirs = [xdg("XDG_DATA_HOME", ".local/share") / "applications", HOME / "Desktop",
            xdg("XDG_CONFIG_HOME", ".config") / "autostart"]
    try:
        out = subprocess.run(["xdg-user-dir", "DESKTOP"], capture_output=True, text=True, timeout=5).stdout.strip()
        if out:
            dirs.append(Path(out))
    except (OSError, subprocess.SubprocessError):
        pass
    for d in dict.fromkeys(dirs):
        if not d.is_dir():
            continue
        for path in d.glob("*.desktop"):
            try:
                text = path.read_text(encoding="utf-8")
            except (OSError, UnicodeDecodeError):
                continue
            if not EXEC_RE.search(text) and OLD not in text:
                continue
            lines = []
            for line in text.splitlines():
                key, sep, val = line.partition("=")
                if sep and key == "Exec":
                    val = EXEC_RE.sub(NEW_BIN, val)
                elif sep and key in ("Icon", "Path"):
                    val = rewrite_path(val, pairs)
                elif sep and key == "Name" and val == "Faugus Launcher":
                    val = "Choutes Play"
                lines.append(f"{key}{sep}{val}" if sep else line)
            name = path.name
            if name.startswith(OLD_ID + "."):
                name = name[len(OLD_ID) + 1:]
            elif name == OLD + ".desktop":
                name = NEW + ".desktop"
            new_path = path.with_name(name)
            if new_path != path and new_path.exists():
                new_path = path  # keep the old file name rather than overwrite
            tmp = new_path.with_name(new_path.name + ".tmp")
            tmp.write_text("\n".join(lines) + "\n", encoding="utf-8")
            os.chmod(tmp, path.stat().st_mode & 0o777)
            os.replace(tmp, new_path)
            if new_path != path:
                path.unlink()


def steam_running():
    return any(Path(p, "comm").read_text().strip() == "steam"
               for p in Path("/proc").glob("[0-9]*") if Path(p, "comm").exists())


def rewrite_steam_shortcuts(pairs=()):
    """Point Steam shortcuts made by Faugus at Choutes Play. False = try later."""
    try:
        import vdf
    except ImportError:
        return True
    roots = [xdg("XDG_DATA_HOME", ".local/share") / "Steam", HOME / ".steam/steam",
             HOME / ".var/app/com.valvesoftware.Steam/.local/share/Steam"]
    files = {p.resolve() for r in roots for p in r.glob("userdata/*/config/shortcuts.vdf")}
    if not files:
        return True
    if steam_running():
        return False
    for path in files:
        try:
            with open(path, "rb") as f:
                data = vdf.binary_load(f)
        except Exception:
            continue
        changed = False
        for entry in data.get("shortcuts", {}).values():
            if not isinstance(entry, dict):
                continue
            opts = entry.get("LaunchOptions", "")
            exe = entry.get("Exe", "")
            if OLD_ID not in opts and OLD not in exe:
                continue
            game = re.search(r"--game (\S+)", opts)
            if not game:
                continue
            flatpak_steam = "com.valvesoftware.Steam" in str(path)
            entry["Exe"] = '"flatpak-spawn"' if flatpak_steam else f'"{NEW_BIN}"'
            entry["LaunchOptions"] = (f"--host {NEW_BIN} " if flatpak_steam else "") + f"--game {game.group(1)}"
            for key in ("StartDir", "icon"):
                val = entry.get(key)
                if isinstance(val, str):
                    q = '"' if val.startswith('"') else ""
                    entry[key] = q + rewrite_path(val.strip('"'), pairs) + q
            changed = True
        if changed:
            shutil.copy2(path, str(path) + ".before-choutes-play")
            tmp = Path(str(path) + ".tmp")
            with open(tmp, "wb") as f:
                vdf.binary_dump(data, f)
            os.replace(tmp, path)
    return True


def faugus_running():
    pattern = re.compile(rb"faugus-launcher|faugus\.(launcher|runner|tray)")
    for p in Path("/proc").glob("[0-9]*"):
        try:
            if pattern.search((p / "cmdline").read_bytes()):
                return True
        except OSError:
            pass
    return False


def remove_user_flatpak():
    if not shutil.which("flatpak"):
        return
    subprocess.run(["flatpak", "uninstall", "--user", "-y", "--noninteractive", OLD_ID],
                   capture_output=True, timeout=300)


def write_marker(state):
    NEW_STATE.mkdir(parents=True, exist_ok=True)
    MARKER.write_text(state + "\n", encoding="utf-8")


def migrate():
    state = MARKER.read_text().strip() if MARKER.exists() else ""
    if state == "done":
        return 0
    if state == "steam-pending":
        if rewrite_steam_shortcuts(path_map([(OLD_PREFIXES, NEW_PREFIXES)])):
            write_marker("done")
        return 0

    sources = old_sources()
    if not sources:
        write_marker("done")
        return 0
    if faugus_running():
        log("Faugus Launcher is running, trying again next time")
        return 0

    before = set()
    for old, new in sources:
        if new == NEW_DATA:
            before |= game_ids(old)
    before.discard(None)

    for old, new in sources:
        if new.exists():
            merge_tree(old, new)
            shutil.rmtree(old)
        else:
            move_tree(old, new)
        log(f"moved {old} to {new}")

    after = game_ids(NEW_DATA)
    missing = before - after
    if missing:
        # Should never happen: the old games.json was moved or merged above.
        log(f"games missing after the move: {sorted(missing)}")
        return 1

    prefix_pairs = move_prefixes()
    pairs = path_map(prefix_pairs)
    rewrite_json_files(pairs)
    rewrite_desktop_files(pairs)

    flatpak_umu = FLATPAK_ROOT / "data/umu"
    host_umu = xdg("XDG_DATA_HOME", ".local/share") / "umu"
    if flatpak_umu.is_dir() and not host_umu.exists():
        move_tree(flatpak_umu, host_umu)

    remove_user_flatpak()
    write_marker("done" if rewrite_steam_shortcuts(pairs) else "steam-pending")
    log(f"done, {len(after)} games")
    return 0


def main():
    if os.geteuid() == 0:
        return 0
    try:
        return migrate()
    except Exception as e:
        log(f"stopped: {e}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
