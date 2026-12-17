#!/usr/bin/env bash
# Starts a ChoutesOS Plasma session on a virtual X screen (Xvfb, KWin in a window of it) and takes
# screenshots of the taskbar: the desktop, the menu, the search and its results, a maximized
# window (the islands out of its way), and the pointer at the bottom edge below each island.
# Run as a normal user inside dbus-run-session. Usage: session.sh OUTPUT_DIRECTORY
set -u
out="$1"
mkdir -p "${out}"
W=1600
H=900
export XDG_RUNTIME_DIR="/tmp/xdg-$(id -u)"
mkdir -p -m 700 "${XDG_RUNTIME_DIR}"
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE XDG_SESSION_DESKTOP=KDE
export KDE_FULL_SESSION=true KDE_SESSION_VERSION=6
# No graphics card: KWin draws with QPainter, the applications in software.
export QT_QUICK_BACKEND=software KWIN_COMPOSE=Q LIBGL_ALWAYS_SOFTWARE=1
# Qt writes its messages to the journal unless told otherwise; there is no journal here.
export QT_FORCE_STDERR_LOGGING=1

Xvfb :99 -screen 0 "${W}x${H}x24" -nolisten tcp > "${out}/xvfb.log" 2>&1 &
sleep 3
x() { DISPLAY=:99 "$@"; }
x kwin_wayland --x11-display :99 --width "${W}" --height "${H}" --xwayland --no-lockscreen \
  --socket wayland-9 > "${out}/kwin.log" 2>&1 &
sleep 8
# KWin's window fills the virtual screen and gets the keyboard.
kwin_window="$(x xdotool search --class kwin 2>/dev/null | tail -n 1)"
echo "KWin window: ${kwin_window:-none}"
echo "--- windows on the X screen:"; x xdotool search --name "." getwindowname %@ 2>&1 | head -20
echo "--- runtime directory:"; ls -la "${XDG_RUNTIME_DIR}"
echo "--- processes:"; ps -eo pid,stat,cmd | grep -E "kwin|Xvfb|Xwayland" | grep -v grep
[[ -n "${kwin_window}" ]] && { x xdotool windowmove "${kwin_window}" 0 0; x xdotool windowfocus "${kwin_window}"; }
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
unset DISPLAY

for daemon in /usr/lib/kactivitymanagerd /usr/lib/kglobalacceld /usr/lib/kf6/kglobalacceld; do
  [[ -x "${daemon}" ]] && "${daemon}" > "${out}/$(basename "${daemon}").log" 2>&1 &
done
kded6 > "${out}/kded6.log" 2>&1 &
sleep 3
plasmashell --no-respawn > "${out}/plasmashell.log" 2>&1 &
sleep 40
echo "--- plasmashell, its first lines:"; head -40 "${out}/plasmashell.log"
if ! pgrep -x plasmashell > /dev/null; then
  echo "--- plasmashell stopped; once more under gdb:"
  timeout 60 gdb -batch -ex run -ex bt --args plasmashell --no-respawn 2>&1 | grep -v "^\[New Thread\|^\[Thread" | tail -60
fi

shot() {
  x import -window root "${out}/$1.png" || echo "screenshot $1 failed"
}
pointer() {
  x xdotool mousemove "$1" "$2"
  sleep "${3:-3}"
}
script() {
  qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"
}

pointer $((W / 2)) $((H / 3))
shot 01-desktop
script 'var b = panels(); for (var p = 0; p < b.length; p++) { var w = b[p].widgets(); var t = []; for (var i = 0; i < w.length; i++) t.push(w[i].type + "#" + w[i].id + (w[i].globalShortcut ? "(" + w[i].globalShortcut + ")" : "")); print(b[p].location + " " + b[p].alignment + " " + b[p].lengthMode + " " + b[p].hiding + " " + b[p].height + ": " + t.join(", ") + "\n"); }' \
  | tee "${out}/panels.txt"

# The menu (the launcher of the panel, as with the Meta key).
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu
sleep 5
shot 02-menu
x xdotool key Escape
sleep 3

# The search box: a click on it opens the search, then typing searches.
search_id="$(sed -n 's/.*org\.choutes\.search#\([0-9]*\).*/\1/p' "${out}/panels.txt" | head -n 1)"
echo "search widget: ${search_id}"
qdbus6 org.kde.kglobalaccel /component/plasmashell org.kde.kglobalaccel.Component.shortcutNames \
  > "${out}/shortcuts.txt" 2>&1
if ! qdbus6 org.kde.kglobalaccel /component/plasmashell org.kde.kglobalaccel.Component.invokeShortcut \
     "activate widget ${search_id}"; then
  # Without the shortcut service: a click where the search box is (left island, after the menu button).
  pointer 150 $((H - 26)) 1
  x xdotool click 1
fi
sleep 5
shot 03-search-open
x xdotool type --delay 120 "system"
sleep 6
shot 04-search-results
x xdotool key ctrl+a
x xdotool type --delay 120 "12*12"
sleep 5
shot 05-search-calculator
x xdotool key Escape
sleep 3

# A maximized window: the islands go out of its way; the pointer at the bottom edge brings back
# only the island below it.
dolphin > "${out}/dolphin.log" 2>&1 &
sleep 10
cat > /tmp/maximize.js <<'JS'
const windows = workspace.windowList();
for (let i = 0; i < windows.length; i++) {
    if (windows[i].normalWindow) {
        windows[i].setMaximize(true, true);
    }
}
JS
qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript /tmp/maximize.js choutes-maximize
qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start
pointer $((W / 2)) $((H / 3)) 5
shot 06-window-maximized
pointer $((W / 2)) $((H - 1)) 4
shot 07-pointer-bottom-centre
pointer $((W / 2)) $((H / 3)) 4
pointer 40 $((H - 1)) 4
shot 08-pointer-bottom-left
pointer $((W / 2)) $((H / 3)) 4
pointer $((W - 40)) $((H - 1)) 4
shot 09-pointer-bottom-right
pointer $((W / 2)) $((H / 3)) 4
pkill dolphin || true
sleep 5
shot 10-desktop-again

grep -n -i 'org\.choutes\|qml.*error\|TypeError\|ReferenceError' "${out}/plasmashell.log" > "${out}/qml-problems.txt" || true
echo "--- QML problems of the ChoutesOS widgets:"
cat "${out}/qml-problems.txt"
for log in "${out}"/*.log "${out}"/*.txt; do
  echo "===== $(basename "${log}")"
  tail -n 60 "${log}"
done
# The screenshots in the log as well (JPEG, base64), for machines that cannot download the
# artifact of the run.
for image in "${out}"/*.png; do
  [[ -f "${image}" ]] || continue
  magick "${image}" -quality 85 "${image%.png}.jpg"
  echo "===== IMAGE $(basename "${image%.png}.jpg")"
  base64 -w 0 "${image%.png}.jpg"
  echo
  echo "===== END IMAGE"
done
