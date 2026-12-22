#!/usr/bin/env bash
# Test of the ChoutesOS transfer window (choutes-settings 0.19.0-33) in an Arch Linux container:
# builds choutes-settings from this checkout and installs only the new parts (the tray widget
# org.choutes.transfers and /etc/xdg/plasmanotifyrc), loads the widget the way Plasma does, then
# copies a big file with KIO under Dolphin's name (the job code Dolphin uses) while the transfer window shows it through
# the real notifications model, and takes pictures in ChoutesOS Dark and Light: running, paused,
# with fewer details, and done.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
pacman -Syu --noconfirm --needed base-devel plasma-workspace kio kde-cli-tools kirigami qqc2-desktop-style \
  plasma-integration breeze breeze-icons cmake extra-cmake-modules xorg-server-xvfb xdotool imagemagick dbus noto-fonts kconfig python >/dev/null
{ pacman -Q plasma-workspace kio kirigami qt6-declarative; } | tee "${OUT}/versions.txt"

useradd -m builder
cp -r "${SRC}/packages/choutes-settings" /tmp/build
chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -50 /tmp/build.log; exit 1; }
pkg=$(ls /tmp/build/choutes-settings-*.pkg.tar.zst)
basename "${pkg}" | tee -a "${OUT}/versions.txt"
bsdtar -tf "${pkg}" | grep -E '^(usr/share/plasma/plasmoids/org.choutes.transfers/|etc/xdg/plasmanotifyrc)' | tee "${OUT}/files.txt"
bsdtar -xf "${pkg}" -C / usr/share/plasma/plasmoids/org.choutes.transfers etc/xdg/plasmanotifyrc

# A copy tool that reports under Dolphin's name, as Dolphin itself does (kioclient has no name).
cmake -S "${SRC}/scripts/transfer-window-test" -B /tmp/copytool -DCMAKE_BUILD_TYPE=Release >/tmp/copytool.log 2>&1 \
  && cmake --build /tmp/copytool >>/tmp/copytool.log 2>&1 || { tail -40 /tmp/copytool.log; exit 1; }
install -m755 /tmp/copytool/dolphin-like-copy /usr/local/bin/dolphin-like-copy

# The system default hides Dolphin's corner pop-ups; an account can turn them back on.
useradd -m -s /bin/bash wafiq
useradd -m -s /bin/bash other
U=/home/wafiq
v1=$(runuser -u wafiq -- env HOME="${U}" kreadconfig6 --file plasmanotifyrc --group Applications --group org.kde.dolphin --key ShowPopups --default true)
runuser -u other -- env HOME=/home/other kwriteconfig6 --file plasmanotifyrc --group Applications --group org.kde.dolphin --key ShowPopups true
v2=$(runuser -u other -- env HOME=/home/other kreadconfig6 --file plasmanotifyrc --group Applications --group org.kde.dolphin --key ShowPopups --default true)
{ echo "new account: Dolphin pop-ups=${v1}"; echo "account that turned them on: Dolphin pop-ups=${v2}"; } | tee "${OUT}/config.txt"
[[ "${v1}" == false && "${v2}" == true ]]

# A big file served slowly (about 8 MB/s), so the copy runs long enough to pause it.
mkdir -p /srv/files /tmp/shots
head -c 360M /dev/urandom > "/srv/files/Grand Theft Auto IV.zip"
cat > /tmp/slow.py <<'PY'
import http.server, os, time, urllib.parse
class H(http.server.BaseHTTPRequestHandler):
    def do_HEAD(self): self.head()
    def head(self):
        p = "/srv/files" + urllib.parse.unquote(self.path)
        self.send_response(200); self.send_header("Content-Length", str(os.path.getsize(p)))
        self.send_header("Content-Type", "application/zip"); self.end_headers(); return p
    def do_GET(self):
        p = self.head()
        try:
            with open(p, "rb") as f:
                while (b := f.read(256 * 1024)):
                    self.wfile.write(b); time.sleep(0.03)
        except (BrokenPipeError, ConnectionResetError):
            pass
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("127.0.0.1", 8000), H).serve_forever()
PY
python3 /tmp/slow.py &
sleep 1

Xvfb :9 -screen 0 1280x900x24 >/dev/null 2>&1 &
sleep 2
mkdir -p /tmp/rt-wafiq && chown wafiq: /tmp/rt-wafiq /tmp/shots && chmod 700 /tmp/rt-wafiq
cp "${SRC}/scripts/transfer-window-test/harness.qml" /tmp/harness.qml
mkdir -p /tmp/schemes
cp "${SRC}/packages/choutes-plasma-theme/ChoutesLight.colors" /tmp/schemes/
bsdtar -xOf "${SRC}/packages/choutes-plasma-theme/choutes-plasma-theme-assets-0.7.0.tar.gz" \
  assets/usr/share/color-schemes/ChoutesDark.colors > /tmp/schemes/ChoutesDark.colors
chmod -R a+r /tmp/schemes /tmp/harness.qml
qml=$(command -v qml6 || echo /usr/lib/qt6/bin/qml)
status=0

# 1. The widget loads as Plasma loads it, without QML errors.
timeout 60 runuser -u wafiq -- env QT_FORCE_STDERR_LOGGING=1 HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt-wafiq \
  QT_QPA_PLATFORM=xcb dbus-run-session -- bash -c 'timeout 12 plasmawindowed org.choutes.transfers' >/tmp/widget.log 2>&1 || true
grep -i "org.choutes.transfers\|qml" /tmp/widget.log | tee "${OUT}/widget.txt" || true
if grep -qiE "org\.choutes\.transfers.*(error|unavailable|not a type|is not installed)|file:///usr/share/plasma/plasmoids/org\.choutes\.transfers.*:[0-9]+" /tmp/widget.log; then
  echo "FAIL: the widget has QML errors"; status=1
fi

# 2. The window with a real copy, in dark and in light.
for scheme in ChoutesDark ChoutesLight; do
  rm -rf "${U}/USB Drive" && mkdir -p "${U}/USB Drive" && chown -R wafiq: "${U}"
  mkdir -p "/tmp/shots/${scheme}" && chown wafiq: "/tmp/shots/${scheme}"
  timeout 170 runuser -u wafiq -- env HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt-wafiq SCHEME="${scheme}" QML="${qml}" \
    dbus-run-session -- bash -c '
    mkdir -p ~/.config && cp "/tmp/schemes/${SCHEME}.colors" ~/.config/kdeglobals
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    export QT_QPA_PLATFORMTHEME=kde QT_QPA_PLATFORM=xcb QT_QUICK_CONTROLS_STYLE=org.kde.desktop
    export QT_FORCE_STDERR_LOGGING=1
    export QT_LOGGING_RULES="qml.debug=true;js.debug=true;org.kde.plasma.notifications*=true"
    "$QML" /tmp/harness.qml -- "/tmp/shots/${SCHEME}" > /tmp/shots/${SCHEME}/harness.log 2>&1 &
    hp=$!
    sleep 4
    echo "== bus names"; dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.ListNames | grep -iE "kuiserver|JobView" || echo "no job server on the bus"
    echo "== harness so far"; cat /tmp/shots/${SCHEME}/harness.log
    dolphin-like-copy "http://127.0.0.1:8000/Grand%20Theft%20Auto%20IV.zip" ~/"USB Drive" > /tmp/shots/${SCHEME}/kio.log 2>&1 &
    # the window is a real window on the screen while the copy runs
    for i in $(seq 1 40); do
      w=$(xdotool search --onlyvisible --name "complete" 2>/dev/null | head -n1)
      [ -n "$w" ] && { echo "screen window: $(xdotool getwindowname $w) $(xdotool getwindowgeometry $w | tr "\n" " ")"; break; }
      sleep 0.5
    done
    ( sleep 120; echo "== harness still running after 120 s"; cat /tmp/shots/${SCHEME}/harness.log /tmp/shots/${SCHEME}/kio.log; kill $hp ) &
    wait $hp; echo "harness exit $?"
  ' 2>&1 | tee "/tmp/shots/${scheme}/run.log" || true
  { grep -v "^$" "/tmp/shots/${scheme}/harness.log" | tail -60; } || true
  { echo "== kio"; cat "/tmp/shots/${scheme}/kio.log"; } || true
  grep -q "harness exit 0" "/tmp/shots/${scheme}/run.log" || { echo "FAIL: ${scheme} run"; status=1; }
  grep -q "window closed by itself" "/tmp/shots/${scheme}/harness.log" || status=1
  ls -l "${U}/USB Drive/" || true
  cmp -s "${U}/USB Drive/Grand Theft Auto IV.zip" "/srv/files/Grand Theft Auto IV.zip" && echo "copy complete and identical" || { echo "FAIL: copy differs"; status=1; }
done

# Pictures on a desktop-like background (the window itself has rounded, see-through corners).
for scheme in ChoutesDark ChoutesLight; do
  [[ ${scheme} == ChoutesDark ]] && bg='#2a1d52-#0d1530' || bg='#cdbdf5-#ece8f8'
  for f in /tmp/shots/${scheme}/*.png; do
    [ -f "${f}" ] || continue
    name="${scheme}-$(basename "${f}" .png)"
    read -r w h < <(magick identify -format '%w %h\n' "${f}")
    magick -size "$((w + 80))x$((h + 60))" -define gradient:angle=120 "gradient:${bg}" "${f}" -gravity center -composite \
      -quality 85 "/tmp/${name}.jpg"
    cp "/tmp/${name}.jpg" "${OUT}/"
    echo "=== BEGIN ${name}.jpg"; base64 -w 0 "/tmp/${name}.jpg"; echo; echo "=== END"
  done
  cp /tmp/shots/${scheme}/*.log "${OUT}/" 2>/dev/null || true
done
ls -l "${OUT}"
exit ${status}
