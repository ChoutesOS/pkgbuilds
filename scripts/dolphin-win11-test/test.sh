#!/usr/bin/env bash
# Test of Dolphin laid out like Windows 11 (choutes-settings 0.19.0-34) in an Arch Linux
# container: builds choutes-settings from this checkout, checks that its dolphinui.rc carries
# the same version number and menus as the dolphinui.rc of the Dolphin that Arch ships (so
# Dolphin takes it), then opens Dolphin before and after, in ChoutesOS Dark and Light, and
# takes pictures.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
pacman -Syu --noconfirm --needed base-devel dolphin plasma-integration breeze breeze-icons papirus-icon-theme \
  xorg-server-xvfb xdotool imagemagick dbus noto-fonts kconfig python xdg-user-dirs curl >/dev/null
pacman -Q dolphin kxmlgui | tee "${OUT}/versions.txt"

useradd -m builder
cp -r "${SRC}/packages/choutes-settings" /tmp/build
chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -50 /tmp/build.log; exit 1; }
pkg=$(ls /tmp/build/choutes-settings-*.pkg.tar.zst)
basename "${pkg}" | tee -a "${OUT}/versions.txt"
bsdtar -tf "${pkg}" | grep -E '^(usr/share/kxmlgui5/|etc/xdg/dolphinrc)' | tee "${OUT}/files.txt"
status=0

# 1. Dolphin takes a dolphinui.rc from the data folders only with a version number at least that
# of its own; its menus must stay the same as Dolphin's.
dver=$(pacman -Q dolphin | awk '{print $2}' | cut -d- -f1)
curl -fsSL --retry 3 "https://raw.githubusercontent.com/KDE/dolphin/v${dver}/src/dolphinui.rc" -o /tmp/stock.rc
bsdtar -xOf "${pkg}" usr/share/kxmlgui5/dolphin/dolphinui.rc > /tmp/ours.rc
rc=0; python3 - /tmp/stock.rc /tmp/ours.rc > "${OUT}/rc-check.txt" <<'PY' || rc=$?
import sys, xml.dom.minidom as m, re
s, o = (open(f).read() for f in sys.argv[1:])
vs, vo = (re.search(r'<gui name="dolphin" version="(\d+)"', t).group(1) for t in (s, o))
print("stock version", vs, "ours", vo)
cut = lambda t: re.sub(r"\s+", "", re.sub(r"<!--.*?-->", "", t, flags=re.S).split("<ToolBar")[0])
print("menus and states same as stock:", cut(s) == cut(o))
sys.exit(0 if vs == vo and cut(s) == cut(o) else 1)
PY
cat "${OUT}/rc-check.txt"; [[ ${rc} -eq 0 ]] || { echo "FAIL: dolphinui.rc does not match Dolphin ${dver}"; status=1; }

# An account with the usual folders and a few files.
useradd -m -s /bin/bash wafiq
U=/home/wafiq
runuser -u wafiq -- bash -c 'xdg-user-dirs-update; cd ~/Documents && for f in "Report 2026.odt" "Budget.ods" "Notes.txt" "Slides.odp"; do echo hello > "$f"; done
  mkdir -p ~/Documents/Projects ~/Documents/Invoices; cd ~/Downloads && head -c 2M /dev/urandom > "Grand Theft Auto IV.zip"; echo x > setup.sh'
Xvfb :9 -screen 0 1280x800x24 >/dev/null 2>&1 &
sleep 2
mkdir -p /tmp/rt && chown wafiq: /tmp/rt && chmod 700 /tmp/rt
mkdir -p /tmp/schemes /tmp/shots && chown wafiq: /tmp/shots
cp "${SRC}/packages/choutes-plasma-theme/ChoutesLight.colors" /tmp/schemes/
bsdtar -xOf "${SRC}/packages/choutes-plasma-theme/choutes-plasma-theme-assets-0.7.0.tar.gz" \
  assets/usr/share/color-schemes/ChoutesDark.colors > /tmp/schemes/ChoutesDark.colors
chmod -R a+r /tmp/schemes

shot() { # NAME SCHEME ICONS
  timeout 90 runuser -u wafiq -- env HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt NAME="$1" SCHEME="$2" ICONS="$3" \
    dbus-run-session -- bash -c '
    rm -rf ~/.config/dolphinrc ~/.local/share/dolphin ~/.local/state/dolphinstaterc
    cp "/tmp/schemes/${SCHEME}.colors" ~/.config/kdeglobals
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "${ICONS}"
    export QT_QPA_PLATFORMTHEME=kde QT_QPA_PLATFORM=xcb QT_FORCE_STDERR_LOGGING=1
    dolphin ~/Documents > "/tmp/shots/${NAME}.log" 2>&1 &
    for i in $(seq 1 40); do w=$(xdotool search --onlyvisible --class dolphin 2>/dev/null | tail -n1); [ -n "$w" ] && break; sleep 0.5; done
    [ -n "$w" ] || { echo "no Dolphin window"; exit 1; }
    sleep 3; xdotool windowmove "$w" 0 0 windowsize "$w" 1100 680; sleep 2; xdotool windowsize "$w" 1100 680; sleep 3
    xdotool getwindowgeometry "$w"
    xdotool mousemove 520 260 click 1; sleep 1.5
    import -window root -crop 1100x680+0+0 "/tmp/shots/${NAME}.png"
    echo "picture ${NAME}"
    if [ "${NAME%-after}" != "${NAME}" ]; then
      xdotool mousemove 1080 22 click 1; sleep 1.5
      import -window root -crop 1100x680+0+0 "/tmp/shots/${NAME}-rowend.png"; xdotool key Escape; sleep 0.5
    fi
    pkill -x dolphin; sleep 2; pkill -9 -x dolphin || true
  ' 2>&1 | tee -a "${OUT}/run.log"
}
for scheme in ChoutesDark ChoutesLight; do
  [[ ${scheme} == ChoutesDark ]] && icons=Papirus-Dark || icons=Papirus
  mv /usr/share/kxmlgui5/dolphin /tmp/off 2>/dev/null || true; rm -f /etc/xdg/dolphinrc
  shot "${scheme}-before" "${scheme}" "${icons}" || status=1
  bsdtar -xf "${pkg}" -C / usr/share/kxmlgui5/dolphin/dolphinui.rc etc/xdg/dolphinrc
  shot "${scheme}-after" "${scheme}" "${icons}" || status=1
done
grep -ih "xmlgui\|kf.xml\|warning" /tmp/shots/*-after.log | sort -u | head -40 | tee "${OUT}/dolphin-warnings.txt" || true

for f in /tmp/shots/*.png; do
  [ -f "${f}" ] || { status=1; continue; }
  name=$(basename "${f}" .png)
  magick "${f}" -quality 85 "/tmp/${name}.jpg"; cp "/tmp/${name}.jpg" "${OUT}/"
  echo "=== BEGIN ${name}.jpg"; base64 -w 0 "/tmp/${name}.jpg"; echo; echo "=== END"
done
exit ${status}
