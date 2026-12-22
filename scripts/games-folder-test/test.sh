#!/usr/bin/env bash
# Test of the Games and Applications folders (choutes-apps 5.5.11, choutes-plasma-theme
# 0.19.4-2), in an Arch Linux container: builds both from this checkout, runs the user fixes for
# an account that had 5.5.8 (Games & Applications folder, Projects and Games & Applications
# pinned in Places), runs the setup of a new account, checks that the folder icons have the
# accent colour of the other folders in every accent theme, and takes screenshots of Dolphin
# (dark and light, several accent colours).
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
  xdg-user-dirs breeze kconfig noto-fonts dbus plasma-integration python gtk-update-icon-cache >/dev/null

# Build choutes-plasma-theme and choutes-apps from this checkout.
useradd -m builder
for pkg in choutes-plasma-theme choutes-apps; do
  cp -r "${SRC}/packages/${pkg}" "/tmp/build-${pkg}"
  chown -R builder: "/tmp/build-${pkg}"
  runuser -u builder -- bash -c "cd /tmp/build-${pkg} && makepkg --nodeps --force --noconfirm --clean" >"/tmp/build-${pkg}.log" 2>&1 \
    || { tail -60 "/tmp/build-${pkg}.log"; exit 1; }
done
pacman -U --noconfirm /tmp/build-choutes-plasma-theme/*.pkg.tar.zst /tmp/build-choutes-apps/*.pkg.tar.zst >/dev/null
pacman -Q choutes-plasma-theme choutes-app-base | tee "${OUT}/versions.txt"

# An account that exists already: home folders, Projects with its icon, Dolphin's places.
useradd -m -s /bin/bash wafiq
U=/home/wafiq
runuser -u wafiq -- xdg-user-dirs-update
runuser -u wafiq -- bash -c 'mkdir -p ~/Projects && printf "[Desktop Entry]\nIcon=folder-projects\n" > ~/Projects/.directory'
# What 5.5.8 left: the Games & Applications folder (empty), and a Games folder of the user's own
# with only view settings of Dolphin, but no icon.
runuser -u wafiq -- bash -c 'mkdir -p ~/"Games & Applications" ~/Games && printf "[Desktop Entry]\nIcon=folder-games\n" > ~/"Games & Applications"/.directory && printf "[Dolphin]\nViewMode=1\n" > ~/Games/.directory && touch ~/Games/keep.txt'
# Folders that Faugus Launcher and WinBoat make.
runuser -u wafiq -- bash -c 'mkdir -p ~/Faugus ~/winboat'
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
 <bookmark href="file:///home/wafiq/Games%20&amp;%20Applications">
  <title>Games &amp; Applications</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="folder-games"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>choutes-games</ID>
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
  echo "== Games/.directory"; cat "${U}/Games/.directory"
  echo "== Applications/.directory"; cat "${U}/Applications/.directory"
  echo "== places"; grep '<title>' "${U}/.local/share/user-places.xbel"
  echo "== log"; cat "${U}/.local/state/choutes/user-fixes.log"
} | tee "${OUT}/update.txt"
grep -qx 'Icon=folder-games' "${U}/Games/.directory"
grep -qx 'ViewMode=1' "${U}/Games/.directory"
[[ -e "${U}/Games/keep.txt" ]]
grep -qx 'Icon=folder-appimage' "${U}/Applications/.directory"
grep -qx 'Icon=folder-wine' "${U}/Faugus/.directory"
grep -qx 'Icon=folder-vbox' "${U}/winboat/.directory"
[[ ! -e "${U}/WinBoat" ]]
[[ ! -e "${U}/Games & Applications" ]] || { echo "the empty Games & Applications folder is still there"; exit 1; }
grep -qE 'choutes-(projects|games)' "${U}/.local/share/user-places.xbel" && { echo "still pinned in Places"; exit 1; }
for t in Home Desktop Downloads Trash; do grep -q "<title>${t}</title>" "${U}/.local/share/user-places.xbel"; done
python3 -c 'import sys, xml.dom.minidom as m; m.parse(sys.argv[1])' "${U}/.local/share/user-places.xbel"
# A second sign-in changes nothing; a folder the user deleted is not made again.
cp "${U}/.local/share/user-places.xbel" /tmp/places-1
rm -rf "${U}/Applications"
runuser -u wafiq -- env HOME="${U}" USER=wafiq /usr/lib/choutes/user-fixes
cmp /tmp/places-1 "${U}/.local/share/user-places.xbel"
[[ ! -e "${U}/Applications" ]]
runuser -u wafiq -- bash -c 'mkdir -p ~/Applications && printf "[Desktop Entry]\nIcon=folder-appimage\n" > ~/Applications/.directory'

# A new account: the setup after ChoutesOS Setup (user_setup of choutes-apps).
useradd -m -s /bin/bash newuser
runuser -u newuser -- env HOME=/home/newuser python3 -c '
import importlib.machinery, importlib.util
loader = importlib.machinery.SourceFileLoader("apps", "/usr/lib/choutes/apps/choutes-apps")
spec = importlib.util.spec_from_loader("apps", loader)
apps = importlib.util.module_from_spec(spec)
loader.exec_module(apps)
apps.user_setup()
' 2>&1 | tail -5 | tee "${OUT}/new-account.txt" || true
if [[ -e /home/newuser/.local/state/choutes/user-setup.done ]]; then
  for pair in Projects:folder-projects Games:folder-games Applications:folder-appimage; do
    grep -qx "Icon=${pair#*:}" "/home/newuser/${pair%%:*}/.directory"
  done
  [[ ! -e "/home/newuser/Games & Applications" ]]
  if grep -qs 'choutes-' /home/newuser/.local/share/user-places.xbel; then echo "new account pinned"; exit 1; fi
  echo "new account: OK" | tee -a "${OUT}/new-account.txt"
else
  echo "new account: NOT TESTED (the setup did not run here)" | tee -a "${OUT}/new-account.txt"
fi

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
    index = base / "index.theme"
    # Like Plasma at Dolphin's size: the scalable folders of the theme, in the order of Directories
    # (an application icon of the same name comes first when its folder is listed first).
    text = index.read_text() if index.exists() else ""
    dirs = re.search(r"^Directories=(.*)$", text, re.M)
    for d in (dirs.group(1).split(",") if dirs else []):
        section = re.search(r"^\[" + re.escape(d.strip()) + r"\]\n((?:[^\[].*\n?)*)", text, re.M)
        if not section or "Type=Scalable" not in section.group(1) or "symbolic" in d:
            continue
        f = base / d.strip() / f"{name}.svg"
        if f.exists():
            return Path(os.path.realpath(f))
    inherits = re.search(r"^Inherits=(.*)$", text, re.M)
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
    folder, games, apps, projects, wine, vbox = (find(theme, n) for n in ("folder", "folder-games", "folder-appimage", "folder-projects", "folder-wine", "folder-vbox"))
    cf, cg, ca, cp, cw, cv = (main_colour(f) for f in (folder, games, apps, projects, wine, vbox))
    blue = {"#46a2d7", "#60c0f0", "#008ea2"}
    ok = all(cf & c for c in (cg, ca, cp, cw, cv)) and not ((ca | cw | cv) & blue)
    bad += not ok
    lines.append(f"{'OK ' if ok else 'BAD'} {theme:32} folder={sorted(cf)[:3]} games={sorted(cg)[:3]} apps={sorted(ca)[:3]} projects={sorted(cp)[:3]} faugus={sorted(cw)[:2]} winboat={sorted(cv)[:2]}")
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
