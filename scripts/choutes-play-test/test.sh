#!/usr/bin/env bash
# Test of Choutes Play (choutes-play 1.0.0) in a container: builds it from this
# checkout, makes real Faugus Launcher 2.7.2 installs with Faugus Launcher's own code (the
# Flatpak layout for one account, the package layout for another), moves them to Choutes Play,
# checks every game, prefix, shortcut and setting, checks the parts of choutes-apps and
# choutes-settings that name Choutes Play, and takes screenshots of Choutes Play.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
pacman -Syu --noconfirm --needed base-devel git meson gettext python python-gobject python-requests python-pillow \
  python-vdf python-psutil python-qrcode python-pefile icoextract gtk4 libadwaita libmanette webkitgtk-6.0 \
  xorg-server-xvfb imagemagick xdotool noto-fonts dbus adwaita-icon-theme hicolor-icon-theme \
  gtk-update-icon-cache procps-ng >/dev/null

# Build choutes-play from this checkout. choutes-proton (about 600 MB) is built by its own test
# build; here a stand-in folder with its compatibilitytool.vdf takes its place.
useradd -m builder
cp -r "${SRC}" /tmp/src && chown -R builder: /tmp/src
runuser -u builder -- bash -c "cd /tmp/src/packages/choutes-play && makepkg --nodeps --force --noconfirm" >/tmp/build.log 2>&1 \
  || { tail -60 /tmp/build.log; exit 1; }
pacman -Udd --noconfirm /tmp/src/packages/choutes-play/choutes-play-*.pkg.tar.zst >/dev/null
# choutes-apps and choutes-settings with their Choutes Play changes still build.
for pkg in choutes-apps choutes-settings; do
  runuser -u builder -- bash -c "cd /tmp/src/packages/${pkg} && makepkg --nodeps --force --noconfirm" >"/tmp/build-${pkg}.log" 2>&1 \
    && echo "ok    ${pkg} builds" || { tail -40 "/tmp/build-${pkg}.log"; echo "FAIL  ${pkg} does not build"; exit 1; }
done
mkdir -p /usr/share/steam/compatibilitytools.d/choutes-proton
cp "${SRC}/packages/choutes-proton/compatibilitytool.vdf" /usr/share/steam/compatibilitytools.d/choutes-proton/
pacman -Ql choutes-play | grep -E 'bin/|autostart|applications/|apps/com|licenses' | tee "${OUT}/files.txt"

# Faugus Launcher 2.7.2 from its developer, to write the installs the way it does.
git clone -q --depth 1 --branch 2.7.2 https://github.com/Faugus/faugus-launcher /tmp/faugus
mkdir -p /app/bin && ln -sf /tmp/faugus/faugus-launcher /app/bin/faugus-launcher
magick -size 600x900 gradient:'#3b2a6b-#a57bff' /tmp/cover.png
magick -size 256x256 xc:'#5b3fd6' /tmp/icon.png
chmod 644 /tmp/cover.png /tmp/icon.png

Xvfb :99 -screen 0 1600x1000x24 >/dev/null 2>&1 &
export DISPLAY=:99
sleep 2

T="${SRC}/scripts/choutes-play-test"
F=io.github.Faugus.faugus-launcher
# wafiq: Faugus Launcher from Flathub.
useradd -m -s /bin/bash wafiq
runuser -u wafiq -- env DISPLAY=:99 HOME=/home/wafiq PYTHONPATH=/tmp/faugus FLATPAK_ID=${F} PATH=/app/bin:/usr/bin \
  XDG_CONFIG_HOME=/home/wafiq/.var/app/${F}/config XDG_DATA_HOME=/home/wafiq/.var/app/${F}/data \
  XDG_STATE_HOME=/home/wafiq/.var/app/${F}/.local/state HOST_XDG_DATA_HOME=/home/wafiq/.local/share \
  python3 "${T}/make-faugus.py"
# amir: Faugus Launcher from a package.
useradd -m -s /bin/bash amir
runuser -u amir -- env DISPLAY=:99 HOME=/home/amir PYTHONPATH=/tmp/faugus python3 "${T}/make-faugus.py"
( cd /home && find wafiq amir -path '*/.cache' -prune -o -print | sort ) > "${OUT}/before.txt"
cp /home/wafiq/.var/app/${F}/config/faugus-launcher/config.json "${OUT}/faugus-config-wafiq.json"
cp /home/wafiq/.var/app/${F}/data/faugus-launcher/games.json "${OUT}/faugus-games-wafiq.json"

# The move: at login (autostart) it runs choutes-play --migrate.
grep -q '^Exec=/usr/bin/choutes-play --migrate$' /etc/xdg/autostart/com.choutes.ChoutesPlay.migrate.desktop
for u in wafiq amir; do
  runuser -u "${u}" -- env HOME="/home/${u}" DISPLAY=:99 /usr/bin/choutes-play --migrate | tee -a "${OUT}/migrate.log"
done
( cd /home && find wafiq amir -path '*/.cache' -prune -o -print | sort ) > "${OUT}/after.txt"

result=0
runuser -u wafiq -- env HOME=/home/wafiq python3 "${T}/verify.py" flatpak | tee "${OUT}/verify-wafiq.txt" || result=1
runuser -u amir -- env HOME=/home/amir python3 "${T}/verify.py" native | tee "${OUT}/verify-amir.txt" || result=1

# Once only: a second run changes nothing.
sum1="$(cd /home/wafiq && find . -type f -not -path './.cache/*' -exec sha256sum {} + | sort | sha256sum)"
runuser -u wafiq -- env HOME=/home/wafiq /usr/bin/choutes-play --migrate
sum2="$(cd /home/wafiq && find . -type f -not -path './.cache/*' -exec sha256sum {} + | sort | sha256sum)"
[[ "${sum1}" == "${sum2}" ]] && echo "ok    a second run changes nothing" || { echo "FAIL  a second run changed files"; result=1; }

# A new account without Faugus Launcher: nothing to move, marked done.
useradd -m -s /bin/bash nadia
runuser -u nadia -- env HOME=/home/nadia /usr/bin/choutes-play --migrate
[[ "$(cat /home/nadia/.local/state/choutes-play/migrated-from-faugus)" == done && ! -e /home/nadia/ChoutesPlay ]] \
  && echo "ok    an account without Faugus Launcher is left as it was" || { echo "FAIL  new account"; result=1; }

# ~/Faugus on another drive than the home: copied, compared, then the original removed; and
# a ~/ChoutesPlay that exists already keeps its folders (a clash gets .from-faugus).
python3 "${T}/move-test.py" | tee "${OUT}/move-test.txt" || result=1

# choutes-apps and choutes-settings: the scripts still parse, Faugus is found for the update.
python3 -c 'import ast,sys; [ast.parse(open(f).read(), f) for f in sys.argv[1:]]' \
  "${SRC}/packages/choutes-apps/choutes-apps" "${SRC}/packages/choutes-apps/choutes-user-fixes" \
  "${SRC}/packages/choutes-settings/choutes-game-mode" && echo "ok    choutes-apps, user fixes and game mode parse"
for s in choutes-apps/choutes-system-update choutes-apps/choutes-profile choutes-settings/choutes-windows-apps; do
  bash -n "${SRC}/packages/${s}" && echo "ok    ${s} parses"
done
sed -n '/^ADDED_PACKAGES=/,/^}$/p;/^faugus_present()/,/^}$/p' "${SRC}/packages/choutes-apps/choutes-system-update" > /tmp/added.sh
mkdir -p /home/amir/.config/faugus-launcher   # what a computer with Faugus Launcher has
added="$(bash -c 'source /tmp/added.sh; pacman() { [[ "$2" != choutes-play ]] && command pacman "$@"; }; missing_added')"
grep -qx choutes-play <<<"${added}" && echo "ok    the system update adds choutes-play where Faugus Launcher is" \
  || { echo "FAIL  system update: ${added}"; result=1; }
rmdir /home/amir/.config/faugus-launcher

# The interface the Settings app uses: read the settings, change one, refuse a bad one.
as_wafiq() { runuser -u wafiq -- env HOME=/home/wafiq "$@"; }
as_wafiq choutes-play --settings-get | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["values"]["default-runner"] and d["choices"]["default-runner"]; print("ok    settings read, version", d["version"])' || result=1
as_wafiq choutes-play --settings-set auto-close-on-launch=true >/dev/null \
  && grep -q '"auto-close-on-launch": "True"' /home/wafiq/.config/choutes-play/config.json \
  && echo "ok    a settings change is saved" || { echo "FAIL  settings change"; result=1; }
if as_wafiq choutes-play --settings-set no-such-setting=1 2>/dev/null; then echo "FAIL  an unknown setting was accepted"; result=1
else echo "ok    an unknown setting is refused"; fi
as_wafiq choutes-play --settings-set auto-close-on-launch=false >/dev/null

# Screenshots of Choutes Play with the moved games.
shot() {   # user name title
  local u="$1" name="$2" title="$3" wid
  for _ in $(seq 1 40); do
    wid="$(xdotool search --name "^${title}$" 2>/dev/null | tail -1 || true)"
    [[ -n "${wid}" ]] && break; sleep 0.5
  done
  [[ -n "${wid}" ]] || { echo "no window ${title}"; return 1; }
  sleep 3
  import -window "${wid}" "${OUT}/${name}.png"
}
runuser -u wafiq -- env HOME=/home/wafiq DISPLAY=:99 GSK_RENDERER=cairo NO_AT_BRIDGE=1 \
  dbus-run-session /usr/bin/choutes-play >"${OUT}/choutes-play.log" 2>&1 &
shot wafiq choutes-play-games "Choutes Play" || result=1
xdotool search --name "^Choutes Play$" windowsize %@ 1280 760 2>/dev/null || true
sleep 2; shot wafiq choutes-play-games "Choutes Play" || true
pkill -f choutes_play || true
# The app icon as the menu shows it.
magick -background none /usr/share/icons/hicolor/scalable/apps/com.choutes.ChoutesPlay.svg -resize 256x256 "${OUT}/app-icon.png"
tail -20 "${OUT}/choutes-play.log"
# The pictures in the log too (base64), for those who cannot download the artifact.
for png in "${OUT}"/*.png; do
  echo "=== BEGIN PNG $(basename "${png}")"; base64 -w0 "${png}"; echo; echo "=== END PNG"
done
chmod -R a+rX "${OUT}"
exit "${result}"
