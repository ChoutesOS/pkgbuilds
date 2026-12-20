# SPDX-License-Identifier: GPL-3.0-or-later
# ChoutesOS 0.19.1: the login splash ("Welcome") is back. Pack 264 had turned it off in every
# account (Engine=none, Theme=None in ~/.config/ksplashrc, written by choutes-user-fixes).
# Run once per account, before Plasma starts: removes exactly those two values, so the
# ChoutesOS splash of the global theme is used again. A splash the user picks later stays.
_choutes_state="${XDG_STATE_HOME:-$HOME/.local/state}/choutes"
_choutes_rc="${XDG_CONFIG_HOME:-$HOME/.config}/ksplashrc"
if [ ! -e "${_choutes_state}/splash-on" ]; then
  if [ -f "${_choutes_rc}" ] && grep -qx 'Engine=none' "${_choutes_rc}" && grep -qx 'Theme=None' "${_choutes_rc}"; then
    sed -i -e '/^Engine=none$/d' -e '/^Theme=None$/d' "${_choutes_rc}" 2>/dev/null || true
  fi
  mkdir -p "${_choutes_state}" 2>/dev/null && echo 0.19.1 > "${_choutes_state}/splash-on" 2>/dev/null
fi
unset _choutes_state _choutes_rc
