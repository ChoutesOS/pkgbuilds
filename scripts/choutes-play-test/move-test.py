#!/usr/bin/python3
"""Two cases of the move of ~/Faugus that one computer cannot show by itself:
1. ~/Faugus on another drive than ~/ChoutesPlay (rename is refused with EXDEV): the folder is
   copied, the copy compared with it, and only then the original removed; a copy that differs
   keeps the original.
2. ~/ChoutesPlay exists already: its folders stay, a folder of the same name gets .from-faugus,
   and the game's prefix path points at it."""
import errno
import json
import os
import sys
import tempfile
from pathlib import Path

home = Path(tempfile.mkdtemp())
os.environ.update(HOME=str(home), XDG_CONFIG_HOME="", XDG_DATA_HOME="", XDG_STATE_HOME="")
import choutes_play.migrate as m

errors = []


def check(ok, what):
    print(("ok    " if ok else "FAIL  ") + what)
    if not ok:
        errors.append(what)


def make_faugus():
    (home / "Faugus/game1/drive_c").mkdir(parents=True)
    (home / "Faugus/game1/drive_c/a.exe").write_bytes(os.urandom(5000))
    (home / "Faugus/game1/dosdevices").mkdir()
    (home / "Faugus/game1/dosdevices/c:").symlink_to("../drive_c")


real_rename = os.rename


def cross_device(src, dst):
    if Path(src).name == "Faugus":
        raise OSError(errno.EXDEV, "Invalid cross-device link")
    return real_rename(src, dst)


# 1. another drive
make_faugus()
os.rename = cross_device
pairs = m.move_prefixes()
check((home / "ChoutesPlay/game1/drive_c/a.exe").is_file() and not (home / "Faugus").exists(),
      "another drive: copied, compared, then the original removed")
check((home / "ChoutesPlay/game1/dosdevices/c:").is_symlink(), "another drive: links stay links")
check(not list(home.glob("*.migrating")), "another drive: no half copy left")

# a copy that differs keeps the original
os.rename = real_rename
import shutil
shutil.rmtree(home / "ChoutesPlay")
make_faugus()
real_copytree = shutil.copytree


def bad_copy(src, dst, *args, **kw):
    shutil.copytree = real_copytree
    real_copytree(src, dst, *args, **kw)
    (Path(dst) / "game1/drive_c/a.exe").write_bytes(b"broken")


shutil.copytree = bad_copy
os.rename = cross_device
try:
    m.move_prefixes()
    check(False, "a copy that differs is refused")
except OSError:
    check((home / "Faugus/game1/drive_c/a.exe").stat().st_size == 5000, "a copy that differs: the original is kept")
check(not (home / "ChoutesPlay").exists(), "a copy that differs: nothing half made")
shutil.copytree = real_copytree
os.rename = real_rename

# 2. ~/ChoutesPlay exists already
(home / "ChoutesPlay/game1").mkdir(parents=True)
(home / "ChoutesPlay/game1/mine.txt").write_text("keep")
(home / "Faugus/game2").mkdir()
pairs = m.move_prefixes()
check((home / "ChoutesPlay/game1/mine.txt").read_text() == "keep", "a folder already in ~/ChoutesPlay is kept")
check((home / "ChoutesPlay/game1.from-faugus/drive_c/a.exe").is_file(), "the Faugus folder of the same name gets .from-faugus")
check((home / "ChoutesPlay/game2").is_dir() and not (home / "Faugus").exists(), "the other folders move, ~/Faugus is gone")
mapped = m.rewrite_json({"prefix": f"{home}/Faugus/game1", "path": f"{home}/Faugus/game2/x.exe"}, m.path_map(pairs))
check(mapped == {"prefix": f"{home}/ChoutesPlay/game1.from-faugus", "path": f"{home}/ChoutesPlay/game2/x.exe"},
      f"paths follow the folders ({mapped})")
check(m.rewrite_path("~/Faugus/game2", m.path_map([(home / "Faugus", home / "ChoutesPlay")])) == f"{home}/ChoutesPlay/game2",
      "a path written with ~ follows too")
check(m.rewrite_path(f"{home}/FaugusOther/x", m.path_map([(home / "Faugus", home / "ChoutesPlay")])) == f"{home}/FaugusOther/x",
      "a folder that only starts with the same letters is not touched")
sys.exit(1 if errors else 0)
