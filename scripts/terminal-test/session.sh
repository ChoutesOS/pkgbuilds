#!/usr/bin/env bash
# Inside one desktop session: window manager, a wallpaper, Terminal, screenshots.
set -uo pipefail
OUT="$1"
result=0
# A compositor with blur, in place of the desktop's own (no window frames here).
if command -v picom >/dev/null; then
  picom --backend glx --blur-method dual_kawase --blur-strength 6 >"${OUT}/picom.log" 2>&1 &
  sleep 2
  pgrep -u "$(id -u)" picom >/dev/null || { picom --backend xrender >>"${OUT}/picom.log" 2>&1 & sleep 2; }
fi
magick -size 1600x1000 gradient:'#2a1650-#8a5cf0' -swirl 60 /tmp/wall.png
display -window root /tmp/wall.png 2>/dev/null &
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
  xdotool windowsize "${wid}" ${geo%x*} ${geo#*x} windowmove "${wid}" 150 110 windowactivate "${wid}" 2>/dev/null
  echo "${pid} ${wid}"
}

kwriteconfig6 --file kdeglobals --group ChoutesOS --key TransparencyEffects true
read -r pid wid < <(term 1300x760 -e /usr/lib/choutes/fastfetch-greeting) || result=1
shot terminal-fastfetch 7
# Rust-glass off from Settings: the open window turns solid at once.
kwriteconfig6 --notify --file kdeglobals --group ChoutesOS --key TransparencyEffects false
shot terminal-glass-off 3
kwriteconfig6 --notify --file kdeglobals --group ChoutesOS --key TransparencyEffects true
shot terminal-glass-on-again 3

# About, from the menu's About action.
svc="$(qdbus6 2>/dev/null | grep -oE 'org\.kde\.konsole-[0-9]+' | head -1)"
path="$(qdbus6 "${svc}" 2>/dev/null | grep -E 'actions/help_about_app$' | head -1)"
echo "About action: ${svc} ${path}"
if [[ -n "${path}" ]]; then
  qdbus6 "${svc}" "${path}" trigger &
else
  qdbus6 "${svc}" 2>/dev/null | head -30
  # The menu bar (Ctrl+Shift+M), then Help, About.
  xdotool windowactivate --sync "${wid}" 2>/dev/null || xdotool windowfocus --sync "${wid}"
  xdotool key --clearmodifiers ctrl+shift+m; sleep 1
  xdotool key --clearmodifiers alt+h; sleep 1; xdotool key a
fi
shot terminal-about 4
xdotool search --name 'About' 2>/dev/null | while read -r w; do xdotool windowclose "$w" 2>/dev/null; done
kill "${pid}" 2>/dev/null; sleep 1

# A text console shows the text logo: the same greeting with the console's TERM.
read -r pid wid < <(term 1300x760 -e env TERM=linux /usr/lib/choutes/fastfetch-greeting) || result=1
shot tty-ascii 5
kill "${pid}" 2>/dev/null
pkill -u "$(id -u)" display 2>/dev/null
tail -15 "${OUT}/terminal.log"
exit "${result}"
