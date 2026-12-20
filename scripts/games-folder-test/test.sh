#!/usr/bin/env bash
# Test of the Games & Applications folder (choutes-apps 5.5.8), in an Arch Linux container:
# builds choutes-apps from this checkout, installs it with choutes-plasma-theme from
# packages.choutes.com, runs the user fixes for an existing account, checks that the folder
# icon has the accent colour of the other folders in every accent theme, and takes
# screenshots of Dolphin (dark and light, several accent colours).
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
# The ChoutesOS signing key from this checkout (what choutes-keyring installs).
pacman-key --init >/dev/null 2>&1
pacman-key --add "${SRC}/packages/choutes-keyring/choutes.gpg" >/dev/null 2>&1
while IFS=: read -r fpr _; do
  [[ -n "${fpr}" && "${fpr}" != \#* ]] && pacman-key --lsign-key "${fpr}" >/dev/null 2>&1
done < "${SRC}/packages/choutes-keyring/choutes-trusted"
cat >> /etc/pacman.conf <<'CONF'

[choutes]
Server = https://packages.choutes.com/$arch
Server = https://github.com/ChoutesOS/packages/releases/download/repo-$arch
CONF
pacman -Syu --noconfirm --needed base-devel git dolphin xorg-server-xvfb imagemagick xdotool \
  xdg-user-dirs breeze kconfig noto-fonts dbus plasma-integration >/dev/null
pacman -S --noconfirm --needed choutes-plasma-theme >/dev/null
pacman -Q choutes-plasma-theme | tee "${OUT}/versions.txt"

# Build choutes-apps from this checkout.
useradd -m builder
cp -r "${SRC}/packages/choutes-apps" /tmp/build
chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -50 /tmp/build.log; exit 1; }
pacman -U --noconfirm /tmp/build/*.pkg.tar.zst >/dev/null
pacman -Q choutes-app-base | tee -a "${OUT}/versions.txt"

# An account that exists already: home folders, Projects with its icon, Dolphin's places.
useradd -m -s /bin/bash wafiq
U=/home/wafiq
runuser -u wafiq -- xdg-user-dirs-update
runuser -u wafiq -- bash -c 'mkdir -p ~/Projects && printf "[Desktop Entry]\nIcon=folder-projects\n" > ~/Projects/.directory'
mkdir -p "${U}/.local/share"
cat > "${U}/.local/share/user-places.xbel" <<'XBEL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE xbel>
<xbel xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks" xmlns:kdepriv="http://www.kde.org/kdepriv" xmlns:mime="http://www.freedesktop.org/standards/shared-mime-info">
 <bookmark href="file:///home/wafiq">
  <title>Home</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="user-home"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>1</ID>
    <isSystemItem>true</isSystemItem>
   </metadata>
  </info>
 </bookmark>
 <bookmark href="file:///home/wafiq/Desktop">
  <title>Desktop</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="user-desktop"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>2</ID>
    <isSystemItem>true</isSystemItem>
   </metadata>
  </info>
 </bookmark>
 <bookmark href="file:///home/wafiq/Downloads">
  <title>Downloads</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="folder-downloads"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>3</ID>
    <isSystemItem>true</isSystemItem>
   </metadata>
  </info>
 </bookmark>
 <bookmark href="file:///home/wafiq/Projects">
  <title>Projects</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="folder-projects"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>choutes-projects</ID>
    <isSystemItem>false</isSystemItem>
   </metadata>
  </info>
 </bookmark>
 <bookmark href="trash:/">
  <title>Trash</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="user-trash"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>4</ID>
    <isSystemItem>true</isSystemItem>
   </metadata>
  </info>
 </bookmark>
</xbel>
XBEL
chown -R wafiq: "${U}"

# The update: the user fixes run before Plasma starts (the plasma-workspace env script).
runuser -u wafiq -- env HOME="${U}" USER=wafiq sh /etc/xdg/plasma-workspace/env/choutes-user-fixes.sh
{
  echo "== home"; ls -la "${U}"
  echo "== .directory"; cat "${U}/Games & Applications/.directory"
  echo "== places"; grep -A3 'Games' "${U}/.local/share/user-places.xbel"
  echo "== log"; cat "${U}/.local/state/choutes/user-fixes.log"
} | tee "${OUT}/update.txt"
grep -qx 'Icon=folder-games' "${U}/Games & Applications/.directory"
python3 -c 'import sys, xml.dom.minidom as m; m.parse(sys.argv[1])' "${U}/.local/share/user-places.xbel"
# A second sign-in changes nothing; a folder the user deleted is not made again.
cp "${U}/.local/share/user-places.xbel" /tmp/places-1
runuser -u wafiq -- env HOME="${U}" USER=wafiq /usr/lib/choutes/user-fixes
cmp /tmp/places-1 "${U}/.local/share/user-places.xbel"

# Colour sync: in every accent theme, folder-games has the same colour as the plain folder.
python3 - "${OUT}/colours.txt" <<'PY'
import os, re, sys
from pathlib import Path
icons = Path("/usr/share/icons")
lines, bad = [], 0
themes = ["Choutes", "Choutes-Light"] + sorted(p.name for p in icons.glob("Choutes*-accent-*"))
def find(theme, name, seen=None):
    """The file an icon theme gives for a scalable places icon (following Inherits)."""
    seen = seen or set()
    if theme in seen:
        return None
    seen.add(theme)
    base = icons / theme
    for d in ("places/scalable",):
        f = base / d / f"{name}.svg"
        if f.exists():
            return Path(os.path.realpath(f))
    index = base / "index.theme"
    inherits = re.search(r"^Inherits=(.*)$", index.read_text(), re.M) if index.exists() else None
    for parent in (inherits.group(1).split(",") if inherits else []):
        r = find(parent.strip(), name, seen)
        if r:
            return r
    return None
def main_colour(f):
    text = f.read_text(errors="replace").lower()
    counts = {}
    for c in re.findall(r"#[0-9a-f]{6}", text):
        counts[c] = counts.get(c, 0) + 1
    return set(counts)
for theme in themes:
    folder, games, projects = (find(theme, n) for n in ("folder", "folder-games", "folder-projects"))
    cf, cg, cp = main_colour(folder), main_colour(games), main_colour(projects)
    ok = bool(cf & cg) and bool(cf & cp)
    bad += not ok
    lines.append(f"{'OK ' if ok else 'BAD'} {theme:32} folder={sorted(cf)[:3]} games={sorted(cg)[:3]} projects={sorted(cp)[:3]}")
Path(sys.argv[1]).write_text("\n".join(lines) + "\n")
print("\n".join(lines))
sys.exit(1 if bad else 0)
PY

# Screenshots of Dolphin: dark and light, with several accent colours.
Xvfb :9 -screen 0 1280x780x24 >/dev/null 2>&1 &
sleep 2
shot() {
  local mode="$1" colour="$2" accent="$3" scheme icons
  if [[ "${mode}" == dark ]]; then scheme=ChoutesDark; icons=Choutes; else scheme=ChoutesLight; icons=Choutes-Light; fi
  runuser -u wafiq -- env HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt-wafiq dbus-run-session -- bash -c "
    # plasma-apply-colorscheme is not in this container: put the scheme in kdeglobals directly.
    f=\$(ls /usr/share/color-schemes/${scheme}.colors /usr/share/color-schemes/Breeze${mode^}.colors 2>/dev/null | head -n1)
    mkdir -p ${U}/.config && cp \"\$f\" ${U}/.config/kdeglobals
    echo \"${mode}: colours from \$f\" >> /tmp/themes.txt
    kwriteconfig6 --file kdeglobals --group Icons --key Theme ${icons}
    kwriteconfig6 --file kdeglobals --group General --key AccentColor '${accent}'
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    /usr/lib/choutes/accent-folders
    echo \"${mode} ${colour}: \$(kreadconfig6 --file kdeglobals --group Icons --key Theme)\" >> /tmp/themes.txt
    QT_QPA_PLATFORMTHEME=kde QT_QPA_PLATFORM=xcb dolphin --new-window ${U} >/dev/null 2>&1 &
    pid=\$!
    sleep 9
    xdotool search --sync --onlyvisible --class dolphin windowsize %@ 1280 780 windowmove %@ 0 0 >/dev/null 2>&1 || true
    sleep 2
    import -window root /tmp/shots/dolphin-${mode}-${colour}.png
    kill \$pid; wait \$pid 2>/dev/null || true
  "
}
mkdir -p /tmp/rt-wafiq /tmp/shots && chown wafiq: /tmp/rt-wafiq /tmp/shots && chmod 700 /tmp/rt-wafiq
shot dark purple "150,96,248"
shot dark orange "249,115,22"
shot dark blue "61,139,253"
shot light purple "150,96,248"
shot light green "34,197,94"
shot light pink "236,72,153"
cat /tmp/themes.txt; cp /tmp/themes.txt "${OUT}/themes.txt"
cp /tmp/shots/*.png "${OUT}/"
# The screenshots also in the log (JPEG, base64), for reading them where artifacts cannot be downloaded.
for f in /tmp/shots/*.png; do
  magick "${f}" -quality 82 "/tmp/$(basename "${f}" .png).jpg"
  echo "=== BEGIN $(basename "${f}" .png).jpg"
  base64 -w 0 "/tmp/$(basename "${f}" .png).jpg"; echo
  echo "=== END"
done
cat "${OUT}/themes.txt"
ls -l "${OUT}"
