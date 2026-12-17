#!/usr/bin/env bash
# Starts a ChoutesOS Plasma session without a screen (KWin's virtual output) and takes
# screenshots of the taskbar: the desktop, the menu, the search, search results, and the
# taskbar while a window covers it. Run as a normal user inside dbus-run-session.
# Usage: session.sh OUTPUT_DIRECTORY
set -u
out="$1"
mkdir -p "${out}"
export XDG_RUNTIME_DIR="/tmp/xdg-$(id -u)"
mkdir -p -m 700 "${XDG_RUNTIME_DIR}"
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE XDG_SESSION_DESKTOP=KDE
export KDE_FULL_SESSION=true KDE_SESSION_VERSION=6
export QT_QUICK_BACKEND=software KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1
# No graphics card: KWin draws with QPainter, the applications in software.
export KWIN_COMPOSE=Q LIBGL_ALWAYS_SOFTWARE=1

gdb -q -batch -ex run -ex bt --args kwin_wayland --virtual --width 1600 --height 900 --xwayland --no-lockscreen --socket wayland-9 \
  > "${out}/kwin.log" 2>&1 &
sleep 8
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
x11="$(ls /tmp/.X11-unix 2>/dev/null | sed -n 's/^X\([0-9]*\)$/:\1/p' | head -n 1)"
echo "Xwayland display: ${x11:-none}"

for daemon in /usr/lib/kactivitymanagerd /usr/lib/kglobalacceld; do
  [[ -x "${daemon}" ]] && "${daemon}" > "${out}/$(basename "${daemon}").log" 2>&1 &
done
kded6 > "${out}/kded6.log" 2>&1 &
sleep 3
plasmashell --no-respawn > "${out}/plasmashell.log" 2>&1 &
sleep 35

shot() {
  spectacle --background --nonotify --fullscreen --output "${out}/$1.png" > /dev/null 2>&1 \
    || echo "screenshot $1 failed"
  sleep 2
}
script() {
  qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"
}

shot 01-desktop
script 'var b = panels(); for (var p = 0; p < b.length; p++) { var w = b[p].widgets(); var t = []; for (var i = 0; i < w.length; i++) t.push(w[i].type + "#" + w[i].id + (w[i].globalShortcut ? "(" + w[i].globalShortcut + ")" : "")); print(b[p].location + " " + b[p].alignment + " " + b[p].lengthMode + " " + b[p].hiding + " " + b[p].height + ": " + t.join(", ") + "\n"); }' \
  | tee "${out}/panels.txt"

# The menu (the launcher of the panel, as with the Meta key).
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu
sleep 5
shot 02-menu
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu
sleep 3

# The search box, opened by its shortcut (as a click does).
search_id="$(sed -n 's/.*org\.choutes\.search#\([0-9]*\).*/\1/p' "${out}/panels.txt" | head -n 1)"
echo "search widget: ${search_id}"
qdbus6 org.kde.kglobalaccel /component/plasmashell org.kde.kglobalaccel.Component.shortcutNames \
  > "${out}/shortcuts.txt" 2>&1
qdbus6 org.kde.kglobalaccel /component/plasmashell org.kde.kglobalaccel.Component.invokeShortcut \
  "activate widget ${search_id}" || true
sleep 5
shot 03-search-open
qdbus6 org.kde.kglobalaccel /component/plasmashell org.kde.kglobalaccel.Component.invokeShortcut \
  "activate widget ${search_id}" || true
sleep 3

# Search results: the same widget in a window of its own (X11, so that text can be typed).
if [[ -n "${x11}" ]]; then
  DISPLAY="${x11}" QT_QPA_PLATFORM=xcb plasmawindowed org.choutes.search > "${out}/plasmawindowed.log" 2>&1 &
  sleep 10
  win="$(DISPLAY="${x11}" xdotool search --onlyvisible --name . 2>/dev/null | tail -n 1)"
  echo "search window: ${win}"
  if [[ -n "${win}" ]]; then
    DISPLAY="${x11}" xdotool windowactivate --sync "${win}" 2>/dev/null || true
    sleep 1
    DISPLAY="${x11}" xdotool type --delay 120 "system"
    sleep 6
    shot 04-search-results
    DISPLAY="${x11}" xdotool key ctrl+a type --delay 120 "12*12"
    sleep 5
    shot 05-search-calculator
  fi
  pkill -f plasmawindowed || true
  sleep 2
fi

# A maximized window: the islands go out of its way, and the desktop is visible again
# when it is closed.
dolphin > "${out}/dolphin.log" 2>&1 &
sleep 8
cat > /tmp/maximize.js <<'JS'
const windows = workspace.windowList();
for (let i = 0; i < windows.length; i++) {
    if (windows[i].normalWindow) {
        windows[i].setMaximize(true, true);
    }
}
JS
id="$(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript /tmp/maximize.js choutes-maximize)"
qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start
sleep 5
shot 06-window-maximized
pkill dolphin || true
sleep 5
shot 07-desktop-again

grep -n -i 'org\.choutes\|qml.*error\|TypeError\|ReferenceError' "${out}/plasmashell.log" > "${out}/qml-problems.txt" || true
echo "--- QML problems of the ChoutesOS widgets:"
cat "${out}/qml-problems.txt"
for log in "${out}"/*.log "${out}"/*.txt; do
  echo "===== $(basename "${log}")"
  tail -n 80 "${log}"
done
# The screenshots in the log as well (JPEG, base64), for machines that cannot download the
# artifact of the run.
for image in "${out}"/*.png; do
  [[ -f "${image}" ]] || continue
  magick "${image}" -resize 1280x -quality 82 "${image%.png}.jpg"
  echo "===== IMAGE $(basename "${image%.png}.jpg")"
  base64 -w 0 "${image%.png}.jpg"
  echo
  echo "===== END IMAGE"
done
