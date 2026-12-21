# SPDX-License-Identifier: GPL-3.0-or-later
# ChoutesOS: the login splash ("Welcome") after signing in. Pack 264 had turned it off in every
# account (Engine=none and Theme=None in ~/.config/ksplashrc, written by choutes-user-fixes).
# Sourced by startplasma before the splash starts.
#
# Once per account (0.19.3): Engine=none and Theme=None are removed, in any spelling, so the
# ChoutesOS splash of /etc/xdg/ksplashrc and the global theme is used again. 0.19.1 did this
# only when both lines were written exactly so. A splash turned off later by the user stays off.
#
# At every sign-in: a Theme= in the account that names a global theme that is not installed
# (with its splash) is removed, because ksplash then shows nothing at all.
_choutes_state="${XDG_STATE_HOME:-$HOME/.local/state}/choutes"
_choutes_rc="${XDG_CONFIG_HOME:-$HOME/.config}/ksplashrc"
if [ -f "${_choutes_rc}" ]; then
  if [ "$(cat "${_choutes_state}/splash-on" 2>/dev/null)" != "0.19.3" ]; then
    sed -i -E -e '/^[[:space:]]*Engine[[:space:]]*=[[:space:]]*[Nn][Oo][Nn][Ee][[:space:]]*$/d' \
              -e '/^[[:space:]]*Theme[[:space:]]*=[[:space:]]*[Nn][Oo][Nn][Ee][[:space:]]*$/d' "${_choutes_rc}" 2>/dev/null || true
  fi
  _choutes_theme="$(sed -n -E 's/^[[:space:]]*Theme[[:space:]]*=[[:space:]]*([^[:space:]]+)[[:space:]]*$/\1/p' "${_choutes_rc}" 2>/dev/null | tail -n 1)"
  case "${_choutes_theme}" in
    ""|*/*) ;;
    *)
      if [ "$(printf %s "${_choutes_theme}" | tr 'A-Z' 'a-z')" != "none" ] \
         && [ ! -f "/usr/share/plasma/look-and-feel/${_choutes_theme}/contents/splash/Splash.qml" ] \
         && [ ! -f "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/look-and-feel/${_choutes_theme}/contents/splash/Splash.qml" ]; then
        sed -i -E '/^[[:space:]]*Theme[[:space:]]*=/d' "${_choutes_rc}" 2>/dev/null || true
      fi ;;
  esac
fi
if [ "$(cat "${_choutes_state}/splash-on" 2>/dev/null)" != "0.19.3" ]; then
  mkdir -p "${_choutes_state}" 2>/dev/null && echo 0.19.3 > "${_choutes_state}/splash-on" 2>/dev/null
fi
unset _choutes_state _choutes_rc _choutes_theme
