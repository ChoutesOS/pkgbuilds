#!/usr/bin/env bash
# Boots a plain Arch Linux VM (the official cloud image) in QEMU, installs Plasma, the
# ChoutesOS wallpapers of packages.choutes.com and the choutes-motion and choutes-plasma-theme
# packages of the branch, logs a test user in to a Plasma Wayland session and takes
# screenshots: the desktop (ChoutesOS taskbar, clock and weather widget, the music widgets
# while a song plays in Elisa), the menu, a tray
# pop-up, a notification, tooltips, windows opening, minimising and closing (animations slowed
# down four times), then the same with ChoutesOS Light. Then an existing account: the old
# ChoutesOS panel, updated by the update script.
# Only for testing: nothing is signed or published. The VM has no password; ssh uses a key
# made for this run. Usage: vm.sh OUTPUT_DIRECTORY SOURCE_DIRECTORY PACKAGE_FILE...
set -u
out="$1"
src="$2"
shift 2
W=1600
H=900
here="$(cd "$(dirname "$0")" && pwd)"
work=/tmp/vm
mkdir -p "${out}" "${work}"
q() { python3 "${here}/qmp.py" "$@"; }
vm() {
  ssh -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 \
    -i "${work}/key" -p 2222 tester@127.0.0.1 "$@"
}
# Apps start through the systemd user manager, so that they get the environment of the Plasma
# session (the KDE platform theme with the dark or light colours), as from the menu.
session='export XDG_RUNTIME_DIR=/run/user/$(id -u) QT_QPA_PLATFORM=wayland DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus; export WAYLAND_DISPLAY=$(cd /run/user/$(id -u) && ls | grep -m1 -x "wayland-[0-9]");'
vs() { vm "${session} $1"; }
wait_ssh() {
  for _ in $(seq 1 120); do vm true 2> /dev/null && return 0; sleep 5; done
  echo "the VM did not answer"; tail -50 "${out}/serial.log"; return 1
}
shot() { q shot "${out}/$1.png"; echo "screenshot $1"; }
# A command in the Plasma session of the second account (olduser).
ovs() {
  vm "sudo -u olduser bash -c 'export XDG_RUNTIME_DIR=/run/user/\$(id -u) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/\$(id -u)/bus; export WAYLAND_DISPLAY=\$(ls /run/user/\$(id -u) | grep -m1 -x wayland-[0-9]); $1'"
}
# The taskbar at other screen sizes and scales: laptops (1366x768, 1280x720) and 1920x1080,
# each at 100 and 125 percent. $1: the tag, $2: the command that runs a command in the session.
sizes() {
  local tag="$1" run="$2" s
  for s in "1366x768 1" "1366x768 1.25" "1280x720 1" "1280x720 1.25" "1920x1080 1" "1920x1080 1.25"; do
    set -- ${s}
    "${run}" "~/mode.sh $1 $2" || true
    sleep 8
    shot "${tag}-size-$1-$2"
    "${run}" "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \"\$(cat ~/panels.js)\"" 2> /dev/null | grep -iE "panel|bar|geometry" | head -6 || true
  done
  "${run}" "~/mode.sh ${W}x${H} 1" || true
  sleep 6
}
start_vm() {
  local accel="-enable-kvm -cpu host"
  [[ -w /dev/kvm ]] || { accel="-accel tcg"; echo "no KVM, slow emulation"; }
  # shellcheck disable=SC2086
  qemu-system-x86_64 ${accel} -machine q35 -m 6144 -smp 4 \
    -drive "file=${work}/arch.qcow2,if=virtio" -drive "file=${work}/seed.iso,if=virtio,format=raw" \
    -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22 \
    -vga none -device "virtio-vga-gl,xres=${W},yres=${H}" -display egl-headless,gl=on -device qemu-xhci -device usb-tablet -device usb-mouse \
    -audiodev none,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0 \
    -qmp unix:/tmp/qmp.sock,server=on,wait=off \
    -serial "file:${out}/serial-$1.log" -daemonize \
  || qemu-system-x86_64 ${accel} -machine q35 -m 6144 -smp 4 \
    -drive "file=${work}/arch.qcow2,if=virtio" -drive "file=${work}/seed.iso,if=virtio,format=raw" \
    -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22 \
    -vga none -device "virtio-vga,xres=${W},yres=${H}" -device qemu-xhci -device usb-tablet -device usb-mouse \
    -audiodev none,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0 \
    -display none -qmp unix:/tmp/qmp.sock,server=on,wait=off \
    -serial "file:${out}/serial-$1.log" -daemonize
}
login() {
  for _ in $(seq 1 30); do vm 'pgrep -x plasmashell > /dev/null' && break; sleep 5; done
  vm 'pgrep -a plasmashell; pgrep -a kwin_wayland'
  sleep 40
}
# A window: open it, frames of the opening, minimise it, frames, bring it back, close it, frames.
window_frames() {
  local tag="$1"
  vs 'kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor 4; qdbus6 org.kde.KWin /KWin reconfigure' > /dev/null 2>&1
  sleep 2
  vs 'systemd-run --user -q --collect konsole'
  q burst "${out}/${tag}-open" 6 120
  sleep 3
  shot "${tag}-window"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Minimize"' > /dev/null 2>&1
  q burst "${out}/${tag}-minimise" 6 120
  sleep 3
  q move 300 $((H - 24)); sleep 3
  shot "${tag}-tooltip"
  q click
  sleep 4
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Close"' > /dev/null 2>&1
  q burst "${out}/${tag}-close" 5 120
  vs 'kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor --delete; qdbus6 org.kde.KWin /KWin reconfigure' > /dev/null 2>&1
  q move $((W / 2)) $((H / 3)); sleep 3
}
# The ChoutesOS window decoration: Dolphin and Konsole side by side, then Dolphin maximised with
# the pointer on the close button and on the maximise button.
decoration() {
  local tag="$1"
  vs 'kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key library; qdbus6 org.kde.KWin /KWin supportInformation | grep -iA3 "^Decoration"' | tee -a "${out}/decoration.txt"
  vs 'systemd-run --user -q --collect dolphin $HOME'; sleep 8
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Quick Tile Left"' > /dev/null 2>&1; sleep 2
  vs 'systemd-run --user -q --collect konsole'; sleep 6
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Quick Tile Right"' > /dev/null 2>&1; sleep 2
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Quick Tile Right"' > /dev/null 2>&1; sleep 2
  q move $((W / 2)) $((H / 2)); sleep 1
  shot "${tag}-09-windows"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Close"' > /dev/null 2>&1; sleep 3
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Maximize"' > /dev/null 2>&1; sleep 3
  q move $((W - 22)) 16; sleep 2
  shot "${tag}-10-close-hover"
  q move $((W - 70)) 16; sleep 2
  shot "${tag}-11-maximise-hover"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Maximize"' > /dev/null 2>&1; sleep 3
  q move $((W / 2)) $((H - 120)); sleep 1
  shot "${tag}-12-window"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Close"' > /dev/null 2>&1; sleep 3
}
# A song plays in Elisa (a music player): the visualizer, the lyrics line and the music player
# card show on the desktop; the window of Elisa is minimised.
music() {
  local tag="$1"
  vs 'qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/lyrics-elisa.js)"'
  vs 'setsid -f elisa ~/Music/song.ogg > /dev/null 2>&1'; sleep 12
  vs 'playerctl -p elisa play; playerctl -l; playerctl -p elisa metadata --format "{{status}} {{artist}} - {{title}}"'
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Minimize"' > /dev/null 2>&1
  q move $((W / 2)) $((H / 3)); sleep 15
  vs 'echo "--- music widgets at sign in:"; journalctl --user -b --no-pager -o cat -u choutes-music-widgets.service | tail -5; grep -cE "plugin=(luisbocanegra.audio.visualizer|com.github.ocelotshark.spotifylyrics|com.mcc45tr.musicplayer)$" ~/.config/plasma-org.kde.plasma.desktop-appletsrc' || true
  shot "${tag}-07-music"
  # Later in the song, where the words are sung (the start is music only, so the lyrics pane waits).
  vs 'playerctl -p elisa position 110; playerctl -p elisa position'; sleep 8
  shot "${tag}-07b-lyrics"
  vs 'playerctl -p elisa pause'; sleep 8
  shot "${tag}-08-music-paused"
  vs 'pkill -x elisa'; sleep 3
}
# What Settings turns on and off: auto-hide, the rust-glass of the taskbar, the music widgets
# (also after a desktop reset, as a change of look does), the weather widget and its city.
settings_switches() {
  local tag="$1"
  vs '/usr/lib/choutes/taskbar-autohide off; /usr/lib/choutes/taskbar-autohide status; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "var p = panels(); for (var i = 0; i < p.length; i++) print(p[i].id + \" \" + p[i].hiding + \" \" + p[i].opacity);"' || true
  vs 'kwriteconfig6 --file kdeglobals --group ChoutesOS --key TransparencyEffects --type bool false; /usr/lib/choutes/taskbar-autohide apply; sleep 2; echo "--- glass off, auto-hide off (want: none opaque):"; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "var p = panels(); var o = []; for (var i = 0; i < p.length; i++) o.push(p[i].hiding + \" \" + p[i].opacity); print(o.join(\", \"));"' || true
  q move $((W / 2)) $((H / 3)); sleep 6
  shot "${tag}-50-glass-off"
  vs 'kwriteconfig6 --file kdeglobals --group ChoutesOS --key TransparencyEffects --type bool true; /usr/lib/choutes/taskbar-autohide on; sleep 2; echo "--- glass on, auto-hide on (want: dodgewindows adaptive):"; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "var p = panels(); var o = []; for (var i = 0; i < p.length; i++) o.push(p[i].hiding + \" \" + p[i].opacity); print(o.join(\", \"));"' || true
  sleep 6
  shot "${tag}-51-glass-on"
  vs '/usr/lib/choutes/weather-settings place Tokyo 35.6895 139.6917; /usr/lib/choutes/weather-settings unit c; /usr/lib/choutes/weather-settings status' || true
  sleep 15
  vs 'echo "--- weather widgets and their place:"; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "var d = desktops(); for (var i = 0; i < d.length; i++) { var w = d[i].widgets(\"org.choutes.weather\"); for (var j = 0; j < w.length; j++) { w[j].currentConfigGroup = [\"General\"]; print(w[j].id + \" \" + w[j].readConfig(\"city\", \"\")); } }"' || true
  shot "${tag}-52-weather-tokyo"
  vs '/usr/lib/choutes/weather-settings off; sleep 2; echo "--- weather widgets after off (want 0):"; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "var n = 0; var d = desktops(); for (var i = 0; i < d.length; i++) n += d[i].widgets(\"org.choutes.weather\").length; print(n);"' || true; sleep 4
  shot "${tag}-53-weather-off"
  vs '/usr/lib/choutes/weather-settings on; /usr/lib/choutes/weather-settings place "" ; /usr/lib/choutes/weather-settings status' || true
  vs '/usr/lib/choutes/music-widgets off; /usr/lib/choutes/music-widgets status' || true; sleep 6
  shot "${tag}-54-music-off"
  vs '/usr/lib/choutes/music-widgets on; /usr/lib/choutes/music-widgets status' || true
  # A desktop reset drops the desktop widgets; the service at login brings them back.
  vs '/usr/lib/choutes/desktop-reset org.choutes.desktop; sleep 35; grep -cE "plugin=(luisbocanegra.audio.visualizer|com.github.ocelotshark.spotifylyrics|com.mcc45tr.musicplayer)$" ~/.config/plasma-org.kde.plasma.desktop-appletsrc; systemctl --user is-enabled choutes-music-widgets.service' || true
  vs 'setsid -f elisa ~/Music/song.ogg > /dev/null 2>&1; sleep 10; playerctl -p elisa play; qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Minimize"' > /dev/null 2>&1 || true
  q move $((W / 2)) $((H / 3)); sleep 12
  shot "${tag}-55-after-reset"
  vs 'pkill -x elisa' || true; sleep 2
  q move 1380 150; sleep 1; q click right; sleep 3
  shot "${tag}-55b-widget-menu-after-reset"
  q keys esc; sleep 1
  q move $((W / 3)) $((H / 2)); sleep 1; q click right; sleep 3
  shot "${tag}-55c-desktop-menu-after-reset"
  q keys esc; sleep 1
  echo "--- system sounds (mean and peak, dB) and the bin icon:"
  vs 'for f in /usr/share/sounds/choutes/stereo/desktop-login.oga /usr/share/sounds/choutes/stereo/message-new-instant.oga; do [ -e "$f" ] && ffmpeg -hide_banner -i "$f" -af volumedetect -f null - 2>&1 | grep -E "mean_volume|max_volume" | sed "s|^|$(basename $f) |"; done; ls -l /usr/share/icons/Choutes/scalable/places/; grep -A4 "scalable/places" /usr/share/icons/Choutes/index.theme' || true
  vs 'setsid -f dolphin trash:/ > /dev/null 2>&1'; sleep 8
  shot "${tag}-56-bin"
  vs 'pkill -x dolphin' || true; sleep 2
}
# The settings of the clock and weather widget: the button under the pointer, the settings,
# a search for Tokyo, the first result picked. Then the widget with Tokyo (set by a script, as
# the settings window is closed without applying), then back to the time zone.
weather_city() {
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var d = desktops(); for (var i = 0; i < d.length; i++) { var w = d[i].widgets(\"org.choutes.weather\"); for (var j = 0; j < w.length; j++) { w[j].currentConfigGroup = [\"General\"]; w[j].writeConfig(\"city\", \"$1\"); w[j].writeConfig(\"latitude\", \"$2\"); w[j].writeConfig(\"longitude\", \"$3\"); w[j].reloadConfig(); print(\"weather widget \" + w[j].id + \": $1\"); } }'"
}
weather_settings() {
  local tag="$1"
  q move 1380 150; sleep 2
  q move 1516 84; sleep 2
  shot "${tag}-13-weather-button"
  q click; sleep 6
  shot "${tag}-14-weather-settings"
  # The city field, the Search button, then Enter picks the first city found and OK saves it.
  q move 853 217; sleep 1; q click; sleep 1
  q type "tokyo"; sleep 1
  q move 1028 217; sleep 1; q click; sleep 6
  shot "${tag}-15-weather-search"
  q move 853 217; sleep 1; q click; sleep 1; q keys ret; sleep 2
  shot "${tag}-16-weather-picked"
  q move 979 735; sleep 1; q click; sleep 15
  q move $((W / 2)) $((H / 3)); sleep 2
  shot "${tag}-17-weather-tokyo"
  vs "grep -E '^(city|latitude)=' ~/.config/plasma-org.kde.plasma.desktop-appletsrc" || true
  weather_city "" "" ""; sleep 15
}
popups() {
  local tag="$1"
  q move $((W / 2)) $((H / 3)); sleep 2
  shot "${tag}-01-desktop"
  q keys meta_l; sleep 1
  q burst "${out}/${tag}-02-menu-opening" 3 100
  sleep 3
  shot "${tag}-02-menu"
  # Letters typed in the menu go nowhere: it has no search field.
  q type "fire"; sleep 2
  shot "${tag}-02a-menu-typed"
  q keys esc; sleep 2
  # The right-click menu of the desktop, with no Enter Edit Mode.
  q move $((W / 2 + 100)) $((H / 2)); sleep 1; q click right; sleep 3
  shot "${tag}-02b-desktop-menu"
  q keys esc; sleep 2
  # The search bar of the taskbar, next to the menu: a click opens the search.
  q move 160 $((H - 26)); sleep 2
  shot "${tag}-02c-search-hover"
  q click; sleep 4
  shot "${tag}-02d0-search-open"
  q type "dolp"; sleep 3
  shot "${tag}-02d-search"
  q keys esc; sleep 2
  # The quick settings panel (Meta+A, as a click on the network, volume and battery pill does).
  q keys meta_l+a; sleep 4
  shot "${tag}-02e-quick-settings"
  q keys esc; sleep 2
  vs "grep -E '^plugin=org\\.(choutes|kde)\\.' ~/.config/plasma-org.kde.plasma.desktop-appletsrc | sort | uniq -c" || true
  vs "grep -A3 ActionPlugins ~/.config/plasma-org.kde.plasma.desktop-appletsrc" || true
  q keys esc; sleep 2
  # The clock of the panel: the calendar pop-up.
  q move $((W - 100)) $((H - 26)); sleep 1; q click; sleep 4
  shot "${tag}-03-calendar"
  q keys esc; sleep 2
  vs 'for i in 1 2 3; do notify-send -a "ChoutesOS" -i choutes-store "Kemas kini sedia $i" "Contoh pemberitahuan kaca rust-glass."; done'
  sleep 0.4
  shot "${tag}-04-notification-opening"
  sleep 3
  shot "${tag}-04-notification"
  sleep 8
  # The clock: the calendar and the list of notifications.
  q move $((W - 100)) $((H - 26)); sleep 1; q click; sleep 4
  shot "${tag}-04b-notification-list"
  q keys esc; sleep 2
  # The volume of the tray: a pop-up with sliders. Then the OSD of the volume.
  vs 'qdbus6 org.kde.kglobalaccel /component/kmix org.kde.kglobalaccel.Component.invokeShortcut increase_volume' > /dev/null 2>&1
  sleep 1
  shot "${tag}-05-osd"
  sleep 3
  vs 'setsid -f krunner > /dev/null 2>&1'; sleep 4
  shot "${tag}-06-krunner"
  q keys esc; sleep 2
}

# Each function of 0.21.1 in the running session, with what it shows and what the files say.
functions_test() {
  local tag="$1"
  q move $((W / 2)) $((H / 3)); sleep 2
  echo "--- Edit Mode action of the desktop (hidden and off):"
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.editMode" || true
  # Right-click on the weather widget of the desktop: no Enter Edit Mode.
  q move 1380 150; sleep 1; q click right; sleep 3
  shot "${tag}-20-widget-menu"
  q keys esc; sleep 2
  # Right-click on the menu button: the quick links.
  q move 26 $((H - 26)); sleep 1; q click right; sleep 3
  shot "${tag}-21-menu-button-links"
  q keys esc; sleep 2
  # Right-click on the search bar and on the apps of the taskbar: no Add Widgets, no panel settings.
  q move 160 $((H - 26)); sleep 1; q click right; sleep 3
  shot "${tag}-22-search-menu"
  q keys esc; sleep 2
  q move $((W / 2)) $((H - 26)); sleep 1; q click right; sleep 3
  shot "${tag}-23-apps-menu"
  q keys esc; sleep 2
  q move $((W - 100)) $((H - 26)); sleep 1; q click right; sleep 3
  shot "${tag}-24-clock-menu"
  q keys esc; sleep 2
  echo "--- desktop lock: menus switched off and panels locked:"
  vs 'grep -A12 "^\[ActionPlugins\]\[[01]\]\[RightButton;NoModifier\]" ~/.config/plasma-org.kde.plasma.desktop-appletsrc; grep -c "^immutability=2" ~/.config/plasma-org.kde.plasma.desktop-appletsrc; grep -A1 "Action Restrictions" /etc/xdg/kdeglobals' || true
  if [ "${tag}" = dark ]; then
    # The cause of the menus coming back: a new layout (as when the look of ChoutesOS changes).
    vs '/usr/lib/choutes/desktop-reset org.choutes.desktop; sleep 30' || true
    sleep 25
    shot "${tag}-24-new-layout"
    echo "--- tray tidy after the new layout (as Settings would run it), and the lock:"
    vs '/usr/lib/choutes/tray-tidy; journalctl --user -b --no-pager -o cat | grep -E "ChoutesOS: (tray|lock|unlock)" | tail -6' || true
    sleep 4
    shot "${tag}-24e-tray-after-tidy"
    vs 'grep -n "^launchers=" ~/.config/plasma-org.kde.plasma.desktop-appletsrc; grep -c "^locked=true\|^immutability=2" ~/.config/plasma-org.kde.plasma.desktop-appletsrc; grep -n "locked" ~/.config/plasmashellrc' || true
    vs 'journalctl --user -b --no-pager -o cat | grep -E "ChoutesOS: (shell|tray|second|old menu|menu|clock|quick)" | tail -12' || true
    q move $((W / 2 + 100)) $((H / 2)); sleep 1; q click right; sleep 3
    shot "${tag}-24a-desktop-menu-after-new-layout"
    q keys esc; sleep 2
    q move 26 $((H - 26)); sleep 1; q click right; sleep 3
    shot "${tag}-24b-menu-button-after-new-layout"
    q keys esc; sleep 2
    q move $((W - 100)) $((H - 26)); sleep 1; q click right; sleep 3
    shot "${tag}-24c-clock-menu-after-new-layout"
    q keys esc; sleep 2
    vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.editMode; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.setEditMode true; sleep 2; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.editMode" || true
    shot "${tag}-24d-edit-mode-asked"
  fi
  vs "grep -A6 'ActionPlugins\]\[1\]' ~/.config/plasma-org.kde.plasma.desktop-appletsrc" || true
  # The bell at the end of the taskbar: the notifications (no power button, no Show Desktop).
  q move $((W - 30)) $((H - 26)); sleep 2
  shot "${tag}-25-bell-hover"
  q click; sleep 3
  shot "${tag}-26-bell-list"
  q keys esc; sleep 2
  echo "--- right bar, clock look, search shortcut, top search, lively wallpaper:"
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var b = panels(); for (var i = 0; i < b.length; i++) { var w = b[i].widgets(); var n = []; for (var j = 0; j < w.length; j++) n.push(w[j].type); print(b[i].location + \" \" + b[i].hiding + \": \" + n.join(\", \")); }'" || true
  vs "grep -E '^(fontSize|dateFormat|dateDisplayFormat|showDate|autoFontAndSize)=' ~/.config/plasma-org.kde.plasma.desktop-appletsrc; grep -E '^(extraItems)=' ~/.config/plasma-org.kde.plasma.desktop-appletsrc" || true
  vs "grep -A2 'org.kde.krunner.desktop' ~/.config/kglobalshortcutsrc; grep -i 'shortcut' ~/.config/plasma-org.kde.plasma.desktop-appletsrc | head -4; grep -H X-KDE-Shortcuts /var/lib/choutes/xdg/applications/org.kde.krunner.desktop /usr/share/applications/org.kde.krunner.desktop" || true
  vs 'ls /usr/share/plasma/wallpapers/org.choutes.animated /usr/share/plasma/wallpapers/org.choutes.animated/contents/ui' || true
  echo "--- QML errors of the desktop since login (nothing is good):"
  vs 'journalctl --user -b --no-pager | grep -iE "qml.*(error|expected token)|file:///usr/share/plasma/plasmoids/org.choutes" | grep -viE "warning: .*binding loop" | tail -15' || true
  # The search of the taskbar with its shortcut: the results open above the taskbar.
  q move $((W / 2)) $((H / 3)); sleep 1
  q keys alt+spc; sleep 3
  shot "${tag}-25a-search-alt-space"
  q type "term"; sleep 3
  shot "${tag}-25b-search-results"
  q keys esc; sleep 2
  # Alt+F2 no longer opens a search bar at the top of the screen.
  q keys alt+f2; sleep 3
  shot "${tag}-25c-no-top-search"
  q keys esc; sleep 2
  # A full window: the taskbar goes; the cursor at the bottom brings it back.
  vs 'setsid -f konsole > /dev/null 2>&1'; sleep 6
  q keys meta_l+pgup; sleep 4   # maximise (Meta+Up only tiles to the top half)
  q move $((W / 2)) $((H / 3)); sleep 3
  shot "${tag}-25d-full-window"
  # A hand pushes against the bottom edge (a tablet alone stops at it and only lights it).
  q move $((W / 2)) $((H - 1)); q push 0 20; sleep 3
  shot "${tag}-25e-bottom-edge"
  q move 160 $((H - 1)); q push 0 20; sleep 3
  shot "${tag}-25f-bottom-left"
  q move $((W / 2)) $((H / 3)); sleep 1
  vs 'pkill -x konsole' || true; sleep 3
  # The clipboard: no icon in the tray, the history opens with Win+V.
  vs 'echo choutes-clipboard-test | wl-copy 2> /dev/null || qdbus6 org.kde.klipper /klipper setClipboardContents "ChoutesOS clipboard test"' || true
  sleep 1
  q move $((W - 200)) $((H - 26)); sleep 1
  q keys meta_l+v; sleep 3
  shot "${tag}-27-win-v"
  q keys esc; sleep 2
  vs "grep -E '^(extraItems|knownItems|shownItems|hiddenItems)=' ~/.config/plasma-org.kde.plasma.desktop-appletsrc" || true
  vs "grep -i -A2 'show-on-mouse-pos' ~/.config/kglobalshortcutsrc" || true
  # Win+. (the emoji picker).
  q keys meta_l+dot; sleep 4
  shot "${tag}-28-emoji"
  q keys esc; sleep 2
  echo "--- donation request service (nothing is good):"
  vs 'qdbus6 org.kde.kded6 /kded org.kde.kded6.loadedModules | grep -i donation' || echo "no donation module"
  echo "--- application style and icons:"
  vs 'kreadconfig6 --group KDE --key widgetStyle; kreadconfig6 --group Icons --key Theme; kwriteconfig6 --group Icons --key Theme breeze; /usr/lib/choutes/favorites-fix; echo "icons after a user chose breeze: $(kreadconfig6 --group Icons --key Theme)"'
  # The weather after a restart of the desktop: shown at once (from what it saved), then updated.
  vs 'systemctl --user restart plasma-plasmashell'; sleep 25
  q move $((W / 2)) $((H / 3)); sleep 1
  shot "${tag}-29-weather-after-restart"
  vs "grep -E '^lastWeather=' ~/.config/plasma-org.kde.plasma.desktop-appletsrc | cut -c1-160" || true
  # 12 hours: the clock of the taskbar set to 12-Hour, then the lock screen.
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var b = panels(); for (var i = 0; i < b.length; i++) { var w = b[i].widgets(\"org.kde.plasma.digitalclock\"); for (var j = 0; j < w.length; j++) { w[j].currentConfigGroup = [\"Appearance\"]; w[j].writeConfig(\"use24hFormat\", 0); w[j].reloadConfig(); print(\"clock \" + w[j].id + \" 12-Hour\"); } }'"
  sleep 8
  vm 'sudo systemctl start choutes-greeter-sync.service; sudo grep -E "^clock" /etc/sddm.conf.d/*.conf /var/lib/choutes/* 2>/dev/null | head; sudo grep -rh "clocks" /var/lib/choutes/lockscreen 2>/dev/null | head -2' || true
  shot "${tag}-30-clock-12h"
  vs 'loginctl lock-session'; sleep 8
  shot "${tag}-31-lock-12h"
  q type abc; sleep 2
  shot "${tag}-31b-lock-password-eye"
  q keys ctrl+a backspace; sleep 1
  q move $((W - 30)) $((H - 30)); sleep 1; q click; sleep 3
  shot "${tag}-32-lock-power"
  vm 'sudo loginctl unlock-sessions'; sleep 6
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var b = panels(); for (var i = 0; i < b.length; i++) { var w = b[i].widgets(\"org.kde.plasma.digitalclock\"); for (var j = 0; j < w.length; j++) { w[j].currentConfigGroup = [\"Appearance\"]; w[j].writeConfig(\"use24hFormat\", 1); w[j].reloadConfig(); } }'"
  echo "--- wallpaper change on the locked desktop:"
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var d = desktops(); for (var i = 0; i < d.length; i++) { d[i].wallpaperPlugin = \"org.kde.image\"; d[i].currentConfigGroup = [\"Wallpaper\", \"org.kde.image\", \"General\"]; d[i].writeConfig(\"Image\", \"file:///usr/share/wallpapers/Choutes-Stack/\"); } print(\"locked \" + locked);'" || true
  sleep 5
  shot "${tag}-33-wallpaper-changed"
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var d = desktops(); for (var i = 0; i < d.length; i++) { d[i].currentConfigGroup = [\"Wallpaper\", \"org.kde.image\", \"General\"]; d[i].writeConfig(\"Image\", \"file:///usr/share/wallpapers/Choutes-Night/\"); }'" || true
  echo "--- administrator prompt (polkit agent):"
  vs 'systemctl --user is-active choutes-polkit-agent.service plasma-polkit-agent.service; systemctl --user status choutes-polkit-agent.service --no-pager | head -5' || true
  vs 'setsid -f konsole > /dev/null 2>&1'; sleep 6
  # From the user manager, as an app of the menu (pkexec refuses to run with no parent).
  vs 'systemd-run --user --collect -q sh -c "pkexec /usr/bin/true > /tmp/pkexec.log 2>&1; echo rc=\$? >> /tmp/pkexec.log"'; sleep 5
  shot "${tag}-35-admin-prompt"
  q type "abc"; sleep 1
  shot "${tag}-35b-admin-typed"
  q keys ret; sleep 5
  shot "${tag}-35c-admin-wrong"
  q keys esc; sleep 3
  vs 'cat /tmp/pkexec.log; journalctl --user -b --no-pager -u choutes-polkit-agent.service | tail -8' || true
  vs 'pkill -x konsole' || true; sleep 2
  echo "--- file picker:"
  vs 'systemd-run --user --collect -q kdialog --getopenfilename /home/tester'; sleep 6
  shot "${tag}-36-file-picker"
  q keys esc; sleep 2
  vs 'grep -A8 "KFileDialog Settings" /etc/xdg/kdeglobals' || true
  echo "--- lively wallpaper with an animated GIF:"
  vs 'ffmpeg -loglevel error -y -f lavfi -i "testsrc2=size=640x360:rate=10:duration=3" ~/lively.gif && ls -l ~/lively.gif' || true
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var d = desktops(); for (var i = 0; i < d.length; i++) { d[i].wallpaperPlugin = \"org.choutes.animated\"; d[i].currentConfigGroup = [\"Wallpaper\", \"org.choutes.animated\", \"General\"]; d[i].writeConfig(\"Source\", \"file:///home/tester/lively.gif\"); d[i].reloadConfig(); }'" || true
  sleep 8
  q move $((W / 2)) $((H / 3)); sleep 1
  shot "${tag}-34-lively-a"
  sleep 1.5
  shot "${tag}-34-lively-b"
  vs "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'var d = desktops(); for (var i = 0; i < d.length; i++) { d[i].wallpaperPlugin = \"org.kde.image\"; }'" || true
  sleep 6
  echo "--- memory of the session (MB):"
  vs 'for p in plasmashell kwin_wayland kded6 ksmserver xdg-desktop-portal-kde; do ps -C $p -o rss= | awk -v n=$p "{s+=\$1} END {printf \"%s %d\n\", n, s/1024}"; done; free -m | head -2'
  vs 'ps -u "$(id -u)" -o rss=,comm= | sort -rn | head -15 | awk "{printf \"%6d MB %s\n\", \$1/1024, \$2}"; ps -u "$(id -u)" -o rss= | awk "{s+=\$1} END {printf \"session total %d MB\n\", s/1024}"'
  if [ "${tag}" = dark ]; then
    echo "--- memory give-back: where it is loaded"
    vs 'for p in plasmashell kwin_wayland kwin_wayland_wrapper Xwayland; do pid=$(pgrep -xo $p) || continue; echo "$p loaded=$(grep -c libchoutes-trim /proc/$pid/maps) LD_PRELOAD_in_env=$(tr "\0" "\n" < /proc/$pid/environ | grep -c "^LD_PRELOAD=.")"; done' || true
    for phase in off on; do
      if [ "${phase}" = off ]; then
        vs 'mkdir -p ~/.config/systemd/user/plasma-plasmashell.service.d && printf "[Service]\nEnvironment=LD_PRELOAD=\n" > ~/.config/systemd/user/plasma-plasmashell.service.d/zz-test-off.conf'
      else
        vs 'rm -f ~/.config/systemd/user/plasma-plasmashell.service.d/zz-test-off.conf'
      fi
      vs 'systemctl --user daemon-reload && systemctl --user restart plasma-plasmashell.service'
      sleep 40
      for i in 1 2 3; do
        q move 26 $((H - 26)); sleep 1; q click; sleep 3; q keys esc; sleep 2
        q move $((W - 26)) $((H - 26)); sleep 1; q click; sleep 3; q keys esc; sleep 2
      done
      sleep 120
      echo "--- memory of the desktop shell, give-back ${phase}:"
      vs 'pid=$(pgrep -xo plasmashell); echo "loaded=$(grep -c libchoutes-trim /proc/$pid/maps)"; grep -E "^(Rss|Pss|Private_Dirty|Anonymous):" /proc/$pid/smaps_rollup; ps -C kwin_wayland -o rss= | awk "{printf \"kwin_wayland rss %d MB\n\", \$1/1024}"; free -m | head -2' || true
    done
  fi
  echo "--- ChoutesOS names of the apps:"
  vs 'grep -h "^Name=" /var/lib/choutes/xdg/applications/org.kde.*.desktop 2>/dev/null | sort | head -20; grep -rl "KDE\|Plasma" /var/lib/choutes/xdg/applications/*.desktop 2>/dev/null | head -3; cat /etc/xdg/kcm-about-distrorc'
  q move 26 $((H - 26)); sleep 1; q click; sleep 3
  shot "${tag}-33-menu-names"
  q keys esc; sleep 2
  # The four taskbar styles (no window open: a big window hides the bars), each with its Start.
  vs 'pkill -x konsole' || true; sleep 2
  vs '/usr/lib/choutes/taskbar-style --list'
  for style in bar dock side islands; do
    vs "/usr/lib/choutes/taskbar-style ${style}" || true
    sleep 18
    vs 'kreadconfig6 --file choutesshellrc --group Appearance --key Look; ls ~/.config/klassy 2>/dev/null' || true
    q move $((W / 2)) $((H / 2)); sleep 1
    shot "${tag}-4x-style-${style}"
    q keys meta_l; sleep 4
    shot "${tag}-4x-style-${style}-start"
    # typing in Start goes to the one search (Start has no search box of its own)
    q type set; sleep 3
    shot "${tag}-4x-style-${style}-typed"
    q keys esc; sleep 2
  done
  # An account that had the old Classic style: the Full Bar and the ChoutesOS decoration at login.
  vs 'kwriteconfig6 --file choutesrc --group Taskbar --key Style seven; mkdir -p ~/.config/klassy; printf "# ChoutesOS taskbar style \"seven\": old\n" > ~/.config/klassy/klassyrc; /usr/lib/choutes/tray-tidy; /usr/lib/choutes/taskbar-style --current; ls ~/.config/klassy' || true
  # Right-click on the taskbar after the styles: still no panel settings.
  q move $((W / 2 - 200)) $((H - 26)); sleep 1; q click right; sleep 3
  shot "${tag}-4y-taskbar-menu-after-styles"
  q keys esc; sleep 2
  # The wallpaper can still be changed from ChoutesOS Settings (same way: a desktop script).
  vs 'plasma-apply-wallpaperimage /usr/share/wallpapers/Choutes-Night/ 2>&1 | tail -1' || true
  vs 'kreadconfig6 --file choutesrc --group Taskbar --key Style; kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft'
}

ssh-keygen -q -t ed25519 -N '' -f "${work}/key"
cat > "${work}/user-data" <<CLOUD
#cloud-config
users:
  - name: tester
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    lock_passwd: true
    ssh_authorized_keys:
      - $(cat "${work}/key.pub")
CLOUD
echo "instance-id: glass-test" > "${work}/meta-data"
cloud-localds "${work}/seed.iso" "${work}/user-data" "${work}/meta-data"
curl -fsSLo "${work}/arch.qcow2" https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2
qemu-img resize -q "${work}/arch.qcow2" 24G

echo "=== first boot"
start_vm 1
ln -sf "${out}/serial-1.log" "${out}/serial.log"
wait_ssh || exit 1
echo "=== Plasma, the ChoutesOS wallpapers and the packages"
scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i "${work}/key" -P 2222 \
  "$@" "${here}/panels.js" "${here}/old-layout.js" "${here}/lyrics-elisa.js" "${here}/mode.sh" "${src}/packages/choutes-keyring/choutes.gpg" "${src}/packages/choutes-keyring/choutes-trusted" \
  tester@127.0.0.1:
vm 'sudo pacman -Sy --noconfirm archlinux-keyring > /dev/null && sudo pacman -Su --noconfirm --needed \
  plasma-desktop plasma-workspace kwin sddm dolphin konsole systemsettings breeze papirus-icon-theme \
  inter-font ttf-jetbrains-mono noto-fonts mesa xorg-server kactivitymanagerd kglobalacceld qt6-tools \
  kirigami-addons ocean-sound-theme xdg-desktop-portal-kde plasma-nm networkmanager plasma-pa pipewire-pulse \
  wireplumber libnotify krunner kdeplasma-addons plasma-integration \
  elisa playerctl wl-clipboard ffmpeg cava kdialog layer-shell-qt qt6-multimedia-ffmpeg qt6-5compat qt6-websockets python-websockets plasma5support bluez-qt plasma-nm plasma-pa powerdevil kitemmodels plasma-activities-stats noto-fonts-cjk > /tmp/pacman.log 2>&1; echo "pacman: $?"; tail -3 /tmp/pacman.log
  sudo pacman-key --add ~/choutes.gpg > /dev/null 2>&1
  while read -r line; do sudo pacman-key --lsign-key "${line%%:*}" > /dev/null 2>&1; done < ~/choutes-trusted
  printf "\n[choutes]\nServer = https://packages.choutes.com/\$arch\n" | sudo tee -a /etc/pacman.conf > /dev/null
  sudo pacman -Sy --noconfirm --needed choutes-wallpapers > /tmp/choutes.log 2>&1; echo "wallpapers: $?"; tail -2 /tmp/choutes.log
  sudo pacman -Udd --noconfirm ~/choutes-decoration-*.pkg.tar.zst ~/choutes-motion-*.pkg.tar.zst ~/choutes-music-widgets-*.pkg.tar.zst ~/choutes-polkit-agent-*.pkg.tar.zst ~/choutes-memory-*.pkg.tar.zst ~/choutes-ui-*.pkg.tar.zst ~/choutes-shell-*.pkg.tar.zst ~/choutes-plasma-theme-*.pkg.tar.zst | tail -2
  # As on a ChoutesOS system (choutes-settings): launchers renamed for ChoutesOS come first.
  printf "%s\n" "XDG_DATA_DIRS=/var/lib/choutes/xdg:\${XDG_DATA_DIRS:-/usr/local/share/:/usr/share/}" | sudo tee /usr/lib/environment.d/60-choutes-xdg.conf
  # A test song: tones with the tags of a known song, so that the lyrics line finds its words.
  mkdir -p ~/Music
  ffmpeg -loglevel error -f lavfi -i "sine=frequency=220:duration=369" -f lavfi -i "sine=frequency=330:duration=369" -f lavfi -i "anoisesrc=d=369:c=pink:a=0.08" -filter_complex "[0][1][2]amix=inputs=3,volume=2,apulsator=hz=2" -metadata title="Get Lucky" -metadata artist="Daft Punk" -metadata album="Random Access Memories" ~/Music/song.ogg; ls -l ~/Music
  sudo timedatectl set-timezone Asia/Kuala_Lumpur
  # KWin with OpenGL (Mesa llvmpipe), so that blur and animations run in the VM.
  printf "KWIN_COMPOSE=O2\nKWIN_EFFECTS_FORCE_ANIMATIONS=1\n" | sudo tee -a /etc/environment > /dev/null
  curl -s -o /dev/null -w "open-meteo: %{http_code}\n" "https://geocoding-api.open-meteo.com/v1/search?count=1&name=Kuala%20Lumpur"
  printf "[Autologin]\nUser=tester\nSession=plasma\n" | sudo tee /etc/sddm.conf.d/99-glass-test.conf > /dev/null
  mkdir -p ~/.config
  printf "[KDE]\nLookAndFeelPackage=org.choutes.desktop\n" > ~/.config/kdeglobals
  printf "[Daemon]\nAutolock=false\nLockOnResume=false\n" > ~/.config/kscreenlockerrc
  sudo systemctl enable sddm NetworkManager 2> /dev/null; sudo systemctl set-default graphical.target 2> /dev/null
  pacman -Qi kuserfeedback drkonqi 2>/dev/null | grep -E "^(Name|Required By|Optional For|Install Reason)"; pacman -Qq | grep -i -E "feedback|telemetry|drkonqi|plasma-welcome" || true
  pacman -Q plasma-desktop plasma-workspace; grep -E "\"(Id|Version|X-Choutes-Plasma|X-Plasma-RootPath)\"" /usr/share/plasma/plasmoids/org.choutes.menu/metadata.json; ls /usr/share/plasma/plasmoids/org.choutes.menu/contents/ui | wc -l
  ls /usr/share/plasma/plasmoids | grep -E "choutes|visualizer|lyrics|musicplayer"; ls /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/ | grep choutes; ls /usr/share/kwin/effects | grep choutes
  find /usr/share/plasma/desktoptheme/choutes -type f | sort'
vm 'sudo poweroff' || true
sleep 15

echo "=== second boot: a new account, ChoutesOS Dark"
start_vm 2
wait_ssh || exit 1
login
echo "--- panels and widgets:"
vs 'qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/panels.js)"' | tee "${out}/panels.txt"
echo "--- KWin effects:"
vs 'qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadedEffects' | tr "\n" " " | tee "${out}/effects.txt"; echo
vs "for e in choutes_windows choutes_popups choutes_minimize blur; do echo \$e \$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded \$e); done"
vs 'qdbus6 org.kde.KWin /KWin supportInformation' | grep -iE "compositing|opengl|renderer|backend|choutes|blur" | head -30
# As after the first start of ChoutesOS: the dark global theme applied (dark windows too).
vs 'plasma-apply-lookandfeel -a org.choutes.desktop'; sleep 12
vs 'kreadconfig6 --file kdeglobals --group General --key ColorScheme; journalctl --user -b --no-pager -o cat | grep -i weather | tail -5'
popups dark
functions_test dark
music dark
settings_switches dark
vs 'journalctl --user -b --no-pager -o cat | grep -iE "music widgets 1.[12].0|lyric|lrclib|org.choutes.menu|kickoff" | tail -12'
vs "grep -B2 -A12 spotifylyrics ~/.config/plasma-org.kde.plasma.desktop-appletsrc | grep -E '^\\[|transparentBackground'" || true
window_frames dark
decoration dark

echo "=== ChoutesOS Light"
vs 'plasma-apply-lookandfeel -a org.choutes.light.desktop' ; sleep 12
popups light
music light
window_frames light
decoration light

sizes new vs

echo "--- QML, plasmashell and KWin messages:"
vs 'journalctl --user -b --no-pager -o cat | grep -iE "qml|choutes|plasmoid|kwin|effect|svg|weather" | grep -v "^$" | grep -v preferences-system | tail -150' \
  | tee "${out}/messages.txt"

echo "=== an existing account: the old ChoutesOS panel, then the update"
vm 'sudo useradd -m -s /bin/bash olduser
  sudo cp ~/panels.js ~/mode.sh /home/olduser/
  sudo -u olduser mkdir -p /home/olduser/.config
  printf "[KDE]\nLookAndFeelPackage=org.choutes.light.desktop\n" | sudo -u olduser tee /home/olduser/.config/kdeglobals > /dev/null
  printf "[Theme]\nname=default\n" | sudo -u olduser tee /home/olduser/.config/plasmarc > /dev/null
  printf "[org.kde.kdecoration2]\nlibrary=org.kde.breeze\ntheme=Breeze\n" | sudo -u olduser tee /home/olduser/.config/kwinrc > /dev/null
  sudo sed -i "s/^User=tester/User=olduser/" /etc/sddm.conf.d/99-glass-test.conf
  sudo cp /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-0.19.6.js /root/u.js
  # The account gets the layout of 0.19.5 first, without the update of 0.19.6 (as an old account).
  sudo mv /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-0.19.6.js /root/
  sudo mv /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-0.21.1.js /root/
  git_layout=/usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js
  sudo cp "${git_layout}" /root/new-layout.js
  sudo cp ~/old-layout.js "${git_layout}"
  sudo systemctl restart sddm'
login
vs 'qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/panels.js)"' 2>/dev/null
vm 'sudo -u olduser bash -c "export XDG_RUNTIME_DIR=/run/user/\$(id -u olduser) WAYLAND_DISPLAY=wayland-1 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/\$(id -u olduser)/bus; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \"\$(cat /home/olduser/panels.js)\""' | tee "${out}/old-panels-before.txt"
shot old-01-before
ovs "~/mode.sh 1366x768 1" || true
sleep 6
shot old-01b-before-1366
vm 'sudo mv /root/choutes-0.19.6.js /root/choutes-0.21.1.js /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/
  sudo cp /root/new-layout.js /usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js
  sudo systemctl restart sddm'
login
vm 'sudo -u olduser bash -c "export XDG_RUNTIME_DIR=/run/user/\$(id -u olduser) WAYLAND_DISPLAY=wayland-1 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/\$(id -u olduser)/bus; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \"\$(cat /home/olduser/panels.js)\""' | tee "${out}/old-panels-after.txt"
vm 'sudo cat /home/olduser/.config/plasmarc; sudo grep -A6 kdecoration2 /home/olduser/.config/kwinrc; sudo grep -A3 ActionPlugins /home/olduser/.config/plasma-org.kde.plasma.desktop-appletsrc'
q move $((W / 2)) $((H / 3)); sleep 2
shot old-02-after
vm 'sudo grep -E "plugin=org.(kde.plasma.kickoff|choutes.menu)|choutesKickoffId" /home/olduser/.config/plasma-org.kde.plasma.desktop-appletsrc; sudo grep -iE "org.choutes.menu|Meta" /home/olduser/.config/kglobalshortcutsrc | head -5' || true
q keys meta_l; sleep 4
shot old-03-menu
q keys esc; sleep 2
sizes old ovs
vm 'cat /tmp/pacman.log' > "${out}/pacman.log" 2> /dev/null
vm 'sudo poweroff' || true

cd "${out}" || exit 1
for f in *.png; do
  convert "${f}" -resize 1200x -quality 78 "${f%.png}.jpg"
  echo "===== IMAGE ${f%.png}.jpg"
  base64 -w 0 "${f%.png}.jpg"
  echo
  echo "===== END IMAGE"
done
ls -l
