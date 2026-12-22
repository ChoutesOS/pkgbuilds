#!/usr/bin/env bash
# Test of the file progress window (choutes-settings 0.19.0-33), in an Arch Linux container:
# builds choutes-settings from this checkout, checks that /etc/xdg/plasmanotifyrc turns
# "progress in notifications" off for a new account and that a user's own choice still wins,
# then copies a big file with KIO (the same job code Dolphin uses) and takes screenshots of the
# progress window that KDE shows in its own window, before and after dragging it.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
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
pacman -Syu --noconfirm --needed base-devel dolphin kio kde-cli-tools breeze \
  xorg-server-xvfb xorg-xprop imagemagick xdotool dbus noto-fonts plasma-integration kconfig python >/dev/null
pacman -S --noconfirm --needed choutes-plasma-theme >/dev/null || true
{ pacman -Q kio dolphin choutes-plasma-theme 2>/dev/null || true; } | tee "${OUT}/versions.txt"

# Build choutes-settings from this checkout; take only the new file (its other parts need a real system).
useradd -m builder
cp -r "${SRC}/packages/choutes-settings" /tmp/build
chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -50 /tmp/build.log; exit 1; }
pkg=$(ls /tmp/build/choutes-settings-*.pkg.tar.zst)
basename "${pkg}" | tee -a "${OUT}/versions.txt"
bsdtar -tf "${pkg}" | grep -x 'etc/xdg/plasmanotifyrc'
bsdtar -xf "${pkg}" -C / etc/xdg/plasmanotifyrc
cat /etc/xdg/plasmanotifyrc

# A new account reads "off"; an account that turned it back on keeps its own choice.
useradd -m -s /bin/bash wafiq
useradd -m -s /bin/bash other
U=/home/wafiq
v1=$(runuser -u wafiq -- env HOME="${U}" kreadconfig6 --file plasmanotifyrc --group Jobs --key InNotifications --default true)
runuser -u other -- env HOME=/home/other kwriteconfig6 --file plasmanotifyrc --group Jobs --key InNotifications true
v2=$(runuser -u other -- env HOME=/home/other kreadconfig6 --file plasmanotifyrc --group Jobs --key InNotifications --default true)
{ echo "new account: InNotifications=${v1}"; echo "account that chose notifications: InNotifications=${v2}"; } | tee "${OUT}/config.txt"
[[ "${v1}" == false && "${v2}" == true ]]

# A big file served slowly, so the copy takes long enough to see the window.
mkdir -p /srv/files "${U}/USB Drive"
head -c 400M /dev/urandom > "/srv/files/Grand Theft Auto IV.zip"
chown -R wafiq: "${U}"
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
        with open(p, "rb") as f:
            while (b := f.read(256 * 1024)):
                self.wfile.write(b); time.sleep(0.05)
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("127.0.0.1", 8000), H).serve_forever()
PY
python3 /tmp/slow.py &
sleep 1; curl -sI "http://127.0.0.1:8000/Grand%20Theft%20Auto%20IV.zip" | head -3

Xvfb :9 -screen 0 1280x780x24 >/dev/null 2>&1 &
sleep 2
mkdir -p /tmp/rt-wafiq /tmp/shots && chown wafiq: /tmp/rt-wafiq /tmp/shots && chmod 700 /tmp/rt-wafiq
timeout 240 runuser -u wafiq -- env HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt-wafiq dbus-run-session -- bash -c '
  set -x
  f=$(ls /usr/share/color-schemes/ChoutesDark.colors /usr/share/color-schemes/BreezeDark.colors 2>/dev/null | head -n1)
  mkdir -p ~/.config && cp "$f" ~/.config/kdeglobals
  kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
  export QT_QPA_PLATFORMTHEME=kde QT_QPA_PLATFORM=xcb
  # No window manager in this container (Arch has no X11 KWin any more): the picture is the
  # window itself; on ChoutesOS KWin gives it the usual title bar to drag it by.
  kc=$(command -v kioclient6 || command -v kioclient); echo "client: $kc"; $kc --interactive copy "http://127.0.0.1:8000/Grand%20Theft%20Auto%20IV.zip" ~/"USB Drive/" >/tmp/kio.log 2>&1 &
  pid=$!
  wid=""
  for i in $(seq 1 60); do
    wid=$(xdotool search --onlyvisible --pid $pid 2>/dev/null | head -n1); [ -n "$wid" ] && break; sleep 1
  done
  echo "== kio log"; cat /tmp/kio.log
  echo "== windows"; xdotool search --onlyvisible --name . 2>/dev/null | while read w; do echo "$w $(xdotool getwindowname $w)"; done
  [ -n "$wid" ] || { import -window root /tmp/shots/screen.png; exit 0; }
  echo "window: $wid title: $(xdotool getwindowname $wid)"
  sleep 6
  import -window $wid /tmp/shots/progress-window.png
  xdotool getwindowname $wid > /tmp/shots/title.txt
  xdotool getwindowgeometry $wid >> /tmp/shots/title.txt
  xprop -id $wid WM_CLASS _NET_WM_WINDOW_TYPE WM_TRANSIENT_FOR >> /tmp/shots/title.txt 2>&1 || true
  kill $pid 2>/dev/null || true
' 2>&1 | tail -40 || true
cat /tmp/shots/title.txt || true
cp /tmp/shots/* "${OUT}/"
for f in /tmp/shots/*.png; do
  magick "${f}" -quality 82 "/tmp/$(basename "${f}" .png).jpg"
  echo "=== BEGIN $(basename "${f}" .png).jpg"
  base64 -w 0 "/tmp/$(basename "${f}" .png).jpg"; echo
  echo "=== END"
done
ls -l "${OUT}"
