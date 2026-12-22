#!/usr/bin/env python3
"""Sets choutes-release to the ChoutesOS version of today (YYYY.MM.DD in Asia/Kuala_Lumpur), so an
update always carries the date of the day it is published, also when the work started earlier.
Run it on the day of the publish, from the root of the repository:
    python3 scripts/release-today.py "ChoutesOS 2026.12.22: what changed."
It changes packages/choutes-release/PKGBUILD (pkgver, pkgrel=1, sum of os-release),
packages/choutes-release/os-release and the note of the new version in notes.json. Run again the
next day, it moves the version (and the note) to that day."""
import datetime
import hashlib
import json
import re
import sys
import zoneinfo
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PKG = ROOT / "packages/choutes-release"
DATE = re.compile(r"\d{4}\.\d{2}\.\d{2}")


def main():
    if len(sys.argv) != 2 or not sys.argv[1].strip():
        sys.exit("usage: release-today.py NOTE   (the note of this ChoutesOS version, in English)")
    today = datetime.datetime.now(zoneinfo.ZoneInfo("Asia/Kuala_Lumpur")).strftime("%Y.%m.%d")
    build = (PKG / "PKGBUILD").read_text()
    old = re.search(r"^pkgver=(\S+)$", build, re.M).group(1)

    release = PKG / "os-release"
    before = release.read_bytes()
    text = before.decode()
    for key in ("PRETTY_NAME", "VERSION", "VERSION_ID"):
        if len(re.findall(rf"^{key}=.*{re.escape(old)}", text, re.M)) != 1:
            sys.exit(f"os-release: {key} with {old} not found exactly once")
        text = re.sub(rf"^({key}=.*?){re.escape(old)}", rf"\g<1>{today}", text, flags=re.M)
    release.write_text(text)

    old_sum = hashlib.sha256(before).hexdigest()
    if build.count(old_sum) != 1:
        sys.exit("PKGBUILD: the sum of os-release not found exactly once")
    build = build.replace(old_sum, hashlib.sha256(text.encode()).hexdigest())
    build = re.sub(r"^pkgver=\S+$", f"pkgver={today}", build, flags=re.M)
    build = re.sub(r"^pkgrel=\S+$", "pkgrel=1", build, flags=re.M)
    (PKG / "PKGBUILD").write_text(build)

    notes_file = ROOT / "notes.json"
    notes = json.loads(notes_file.read_text())
    versions = notes.setdefault("choutes-release", {})
    if old != today and DATE.fullmatch(old) and f"{old}-1" in versions and old not in published():
        versions.pop(f"{old}-1")   # the note of a version that was never published moves to today
    versions[f"{today}-1"] = sys.argv[1].strip()
    notes_file.write_text(json.dumps(notes, ensure_ascii=False, indent=4) + "\n")
    print(f"choutes-release {old} -> {today}-1")


def published():
    """The versions of choutes-release that are in a release branch already (never removed)."""
    import subprocess
    out = subprocess.run(["git", "-C", str(ROOT), "show", "origin/release1:packages/choutes-release/PKGBUILD"],
                         capture_output=True, text=True).stdout
    found = re.search(r"^pkgver=(\S+)$", out, re.M)
    return {found.group(1)} if found else set()


if __name__ == "__main__":
    main()
