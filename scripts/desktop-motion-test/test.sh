#!/bin/bash
# Test of choutes-motion in a real KWin: KWin (Wayland, nested in a virtual X screen, software
# OpenGL) loads the three ChoutesOS effects, a Qt test window opens, shows a menu and a dialog,
# minimises and closes; the screen is recorded and frames are printed as base64 PNG sheets.
set -uo pipefail
SRC="$1"; OUT="$2"
mkdir -p "$OUT"
pacman -Syu --noconfirm --needed kwin xorg-server-xvfb mesa qt6-wayland pyside6 ffmpeg imagemagick \
  dbus noto-fonts ttf-dejavu >/tmp/pacman.log 2>&1 || { tail -50 /tmp/pacman.log; exit 1; }
pacman -Q kwin qt6-base pyside6 | tee "$OUT/versions.txt"
# KWin carries a file capability (CAP_SYS_NICE) that a container may not grant; the test runs without it.
setcap -r /usr/bin/kwin_wayland 2>/dev/null || true

for id in choutes_windows choutes_popups choutes_minimize; do
  install -Dm644 "$SRC/packages/choutes-motion/$id.json" "/usr/share/kwin/effects/$id/metadata.json"
  install -Dm644 "$SRC/packages/choutes-motion/$id.js" "/usr/share/kwin/effects/$id/contents/code/main.js"
done

useradd -m tester
H=/home/tester
install -d -o tester "$H/.config" /run/user/1000 2>/dev/null; chown tester /run/user/1000; chmod 700 /run/user/1000
install -Dm644 "$SRC/packages/choutes-plasma-theme/kwinrc" "$H/.config/kwinrc"
printf '\n[Compositing]\nBackend=OpenGL\nLatencyPolicy=High\n' >> "$H/.config/kwinrc"
# Slow motion (x3) so the recording catches the spring.
printf '[KDE]\nAnimationDurationFactor=3\n' > "$H/.config/kdeglobals"
cp "$SRC/scripts/desktop-motion-test/client.py" /tmp/client.py
chown -R tester "$H"

cat > /tmp/run.sh <<'RUN'
set -u
export XDG_RUNTIME_DIR=/run/user/$(id -u) QT_QPA_PLATFORM=wayland LIBGL_ALWAYS_SOFTWARE=1
(Xvfb :99 -screen 0 1280x800x24 +extension GLX >/tmp/xvfb.log 2>&1; echo "xvfb exit $?" >> /tmp/xvfb.log) &
sleep 2
export DISPLAY=:99
QT_LOGGING_RULES="kwin_scripting=true;kwin_effects=true" \
  bash -c 'kwin_wayland --x11-display :99 --width 1280 --height 800 --socket wayland-9 >/tmp/kwin.log 2>&1; echo "kwin exit $?" >> /tmp/kwin.log' &
for i in $(seq 1 40); do [ -S "$XDG_RUNTIME_DIR/wayland-9" ] && break; sleep 0.5; done
sleep 3
ls -la "$XDG_RUNTIME_DIR" > /tmp/ps.txt; ps aux >> /tmp/ps.txt
export WAYLAND_DISPLAY=wayland-9
dbus-send --session --print-reply --dest=org.kde.KWin /Effects org.freedesktop.DBus.Properties.Get \
  string:org.kde.kwin.Effects string:loadedEffects > /tmp/loaded.txt 2>&1
dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.supportInformation > /tmp/support.txt 2>&1
ffmpeg -loglevel error -f x11grab -framerate 30 -video_size 1280x800 -i :99 -t 26 -y /tmp/rec.mp4 &
FF=$!
sleep 0.5
python3 /tmp/client.py > /tmp/client.log 2>&1; echo "client exit $?" >> /tmp/client.log
wait $FF
RUN
runuser -u tester -- dbus-run-session -- bash /tmp/run.sh
cp /tmp/kwin.log /tmp/client.log /tmp/loaded.txt /tmp/rec.mp4 "$OUT/" 2>/dev/null
echo "== loaded effects"; cat /tmp/loaded.txt
echo "== compositing"; grep -iE "compositing|OpenGL renderer|OpenGL platform|Effect|choutes" /tmp/support.txt | head -60
echo "== client"; cat /tmp/client.log
echo "== kwin log"; tail -60 /tmp/kwin.log; echo "== xvfb log"; tail -20 /tmp/xvfb.log; echo "== ps"; cat /tmp/ps.txt; getcap /usr/bin/kwin_wayland; ls -la /usr/bin/kwin_wayland
[ -s /tmp/rec.mp4 ] || { echo "no recording"; tail -40 /tmp/kwin.log; exit 1; }

# Frames: for each step, 12 frames (0.4 s apart at x3 slow motion = ~0.13 s real) in one sheet.
mkdir -p /tmp/frames "$OUT/sheets"
while read -r _ t name; do
  case "$name" in quit) continue;; esac
  start=$(python3 -c "print(max(0, $t + 0.5))")
  ffmpeg -loglevel error -ss "$start" -i /tmp/rec.mp4 -t 2.4 -vf "fps=5,scale=480:-1" "/tmp/frames/${name}-%02d.png"
  montage /tmp/frames/${name}-*.png -tile 4x -geometry +4+4 -background '#111' "$OUT/sheets/${name}.png" 2>/dev/null \
    && convert "$OUT/sheets/${name}.png" -quality 70 "$OUT/sheets/${name}.jpg"
done < <(grep '^MARK' /tmp/client.log)
ls -la "$OUT/sheets"
for f in "$OUT"/sheets/*.jpg; do
  echo "== IMAGE $(basename "$f")"; base64 -w0 "$f"; echo; echo "== END"
done
