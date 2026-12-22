#!/usr/bin/env python3
"""The index of the repository for packages.choutes.com.

repo-index.py FILES_DB OUT_DIR [REPO_NAME]

FILES_DB is <repo>.files.tar.zst made by repo-add (it holds the desc of every package and its
files). Writes, next to the database in OUT_DIR:
  <repo>-index.json   every package with its details (description, licences, dependencies, ...)
  <repo>-files.json   the files of every package
The website reads them, because a Cloudflare Worker cannot unpack a zstd database itself.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

FIELDS = {  # repo-add field: (key, is a list)
    "FILENAME": ("filename", False), "NAME": ("name", False), "BASE": ("base", False),
    "VERSION": ("version", False), "DESC": ("desc", False), "CSIZE": ("csize", False),
    "ISIZE": ("isize", False), "SHA256SUM": ("sha256", False), "URL": ("url", False),
    "LICENSE": ("licenses", True), "ARCH": ("arch", False), "BUILDDATE": ("builddate", False),
    "PACKAGER": ("packager", False), "GROUPS": ("groups", True), "DEPENDS": ("depends", True),
    "OPTDEPENDS": ("optdepends", True), "MAKEDEPENDS": ("makedepends", True),
    "PROVIDES": ("provides", True), "CONFLICTS": ("conflicts", True), "REPLACES": ("replaces", True),
}


def sections(text):
    out, key = {}, None
    for line in text.splitlines():
        if line.startswith("%") and line.endswith("%") and len(line) > 2:
            key = line[1:-1]
            out[key] = []
        elif line and key:
            out[key].append(line)
        elif not line:
            key = None
    return out


def main():
    db, outdir = sys.argv[1], sys.argv[2]
    repo = sys.argv[3] if len(sys.argv) > 3 else "choutes"
    with tempfile.TemporaryDirectory() as tmp:
        tool = "bsdtar" if shutil.which("bsdtar") else "tar"   # bsdtar comes with pacman (libarchive)
        subprocess.run([tool, "-xf", db, "-C", tmp], check=True)
        packages, files = [], {}
        for entry in sorted(os.listdir(tmp)):
            desc_path = os.path.join(tmp, entry, "desc")
            if not os.path.isfile(desc_path):
                continue
            sec = sections(open(desc_path, encoding="utf-8").read())
            p = {}
            for field, (key, many) in FIELDS.items():
                values = sec.get(field, [])
                p[key] = values if many else (values[0] if values else "")
            for key in ("csize", "isize", "builddate"):
                p[key] = int(p[key]) if str(p[key]).isdigit() else 0
            packages.append(p)
            files_path = os.path.join(tmp, entry, "files")
            if os.path.isfile(files_path):
                files[p["name"]] = sections(open(files_path, encoding="utf-8").read()).get("FILES", [])
    if not packages:
        sys.exit("repo-index: no packages in " + db)
    packages.sort(key=lambda p: p["name"])
    updated = max(p["builddate"] for p in packages)
    index = {"repository": repo, "arch": "x86_64", "generated": int(time.time()), "updated": updated,
             "packages": packages}
    with open(os.path.join(outdir, f"{repo}-index.json"), "w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False, separators=(",", ":"))
    with open(os.path.join(outdir, f"{repo}-files.json"), "w", encoding="utf-8") as f:
        json.dump(files, f, ensure_ascii=False, separators=(",", ":"))
    print(f"repo-index: {len(packages)} packages")


if __name__ == "__main__":
    main()
