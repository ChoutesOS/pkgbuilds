#!/usr/bin/env bash
# Inside one desktop session: window manager, a wallpaper, Terminal, screenshots.
set -uo pipefail
OUT="$1"
result=0
magick -size 1280x1024 gradient:'#2a1650-#8a5cf0' -swirl 60 /tmp/wall.png
display -geometry 1280x1024+0+0 -backdrop -window root /tmp/wall.png 2>/dev/null &
display -geometry +0+0 /tmp/wall.png 2>/dev/null &
sleep 2

shot() { sleep "${2:-4}"; import -window root "${OUT}/$1.png" && echo "shot $1"; }
term() {   # window size, then the command for Terminal
  local geo="$1"; shift
  choutes-terminal --hold "$@" >>"${OUT}/terminal.log" 2>&1 &
  local pid=$! wid=""
  for _ in $(seq 1 60); do
    wid="$(xdotool search --onlyvisible --pid "${pid}" 2>/dev/null | tail -1)"; [[ -n "${wid}" ]] && break; sleep 0.5
  done
  [[ -n "${wid}" ]] || { echo "no Terminal window"; return 1; }
  xdotool windowsize "${wid}" ${geo%x*} ${geo#*x} windowmove "${wid}" 40 60 windowactivate "${wid}" 2>/dev/null
  echo "${pid} ${wid}"
}

kwriteconfig6 --file kdeglobals --group ChoutesOS --key TransparencyEffects true
read -r pid wid < <(term 1200x740 -e /usr/lib/choutes/fastfetch-greeting) || result=1
shot terminal-fastfetch 7
# Rust-glass: with the switch on, the window asks the desktop for a blurred see-through
# background; switched off in Settings, the open window turns solid at once.
glass() { xprop -id "${wid}" _KDE_NET_WM_BLUR_BEHIND_REGION 2>/dev/null | grep -qv 'not found' && echo blur || echo solid; }
echo "window colour depth: $(xwininfo -id "${wid}" | awk '/Depth:/{print $2}') (32 = can be see-through)"
g1="$(glass)"
kwriteconfig6 --notify --file kdeglobals --group ChoutesOS --key TransparencyEffects false; sleep 3
g2="$(glass)"
kwriteconfig6 --notify --file kdeglobals --group ChoutesOS --key TransparencyEffects true; sleep 3
g3="$(glass)"
echo "rust-glass on: ${g1}, switched off: ${g2}, on again: ${g3}" | tee "${OUT}/glass.txt"
[[ "${g1} ${g2} ${g3}" == "blur solid blur" ]] && echo "ok    rust-glass follows the Settings switch" || { echo "FAIL  rust-glass switch"; result=1; }

# About, from the menu's About action.
svc="$(qdbus6 2>/dev/null | grep -oE 'org\.kde\.konsole-[0-9]+' | head -1)"
path="$(qdbus6 "${svc}" 2>/dev/null | grep -E 'actions/help_about_app$' | head -1)"
echo "About action: ${svc} ${path}"
if [[ -n "${path}" ]]; then
  qdbus6 "${svc}" "${path}" trigger &
else
  # The menu button at the top right; About is its last line.
  read -r ax ay aw < <(xwininfo -id "${wid}" | awk '/Absolute upper-left X/{x=$4} /Absolute upper-left Y/{y=$4} /Width:/{w=$2} END{print x, y, w}')
  echo "window at ${ax},${ay} width ${aw}"
  xdotool mousemove --sync $((ax + aw - 40)) $((ay + 18)); sleep 0.5
  xdotool mousemove --sync $((ax + aw - 18)) $((ay + 18)); sleep 0.8
  xdotool mousedown 1; sleep 0.2; xdotool mouseup 1; sleep 2
  xdotool getmouselocation
  shot terminal-menu 1
  xdotool key Escape; sleep 1
  # Find Action (Ctrl+Alt+I), then About Terminal.
  xdotool key --clearmodifiers ctrl+alt+i; sleep 2
  xdotool type --delay 80 "About"; sleep 1; xdotool key Return
fi
shot terminal-about 4
xdotool search --name 'About' 2>/dev/null | while read -r w; do xdotool windowclose "$w" 2>/dev/null; done
kill "${pid}" 2>/dev/null; sleep 1

# A text console shows the text logo: the same greeting with the console's TERM.
read -r pid wid < <(term 1200x740 -e env TERM=linux /usr/lib/choutes/fastfetch-greeting) || result=1
shot tty-ascii 5
kill "${pid}" 2>/dev/null
pkill -u "$(id -u)" display 2>/dev/null
tail -15 "${OUT}/terminal.log"
exit "${result}"
