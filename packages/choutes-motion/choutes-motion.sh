# SPDX-License-Identifier: GPL-2.0-or-later
# ChoutesOS: the desktop moves like rust-glass (choutes-motion). Sourced by startplasma before
# KWin starts.
#
# Once per account (1.0.0): the KWin animations that ChoutesOS used before (Scale, Glide, Fade,
# Squash, Magic Lamp, Fading Pop-ups and Sliding Pop-ups) are turned off in ~/.config/kwinrc, so
# that the ChoutesOS Windows, Pop-ups and Minimise effects do the work. Older updates wrote
# squashEnabled and magiclampEnabled into every account, so the defaults of /etc/xdg/kwinrc alone
# do not reach them. An animation that the user turns back on later stays on: the ChoutesOS
# effects then leave that part to it.
_choutes_state="${XDG_STATE_HOME:-$HOME/.local/state}/choutes"
if [ "$(cat "${_choutes_state}/motion" 2>/dev/null)" != "1.0.0" ] && command -v kwriteconfig6 >/dev/null 2>&1; then
  for _choutes_effect in scale glide fade squash magiclamp fadingpopups slidingpopups; do
    kwriteconfig6 --file kwinrc --group Plugins --key "${_choutes_effect}Enabled" --type bool false 2>/dev/null || true
  done
  mkdir -p "${_choutes_state}" 2>/dev/null && echo 1.0.0 > "${_choutes_state}/motion" 2>/dev/null
fi
unset _choutes_state _choutes_effect
