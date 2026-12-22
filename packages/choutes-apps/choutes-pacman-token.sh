# SPDX-License-Identifier: GPL-3.0-or-later
# ChoutesOS: the key that lets pacman install updates for Software and installer
# (see /usr/lib/choutes/pacman-guard). Sourced by root helpers. choutes_pacman_token makes
# a random key (once per helper), keeps it in /run/choutes/pacman-tokens (readable by root
# only), exports it as CHOUTES_PACMAN_TOKEN, and removes it when the helper ends.
choutes_pacman_token() {
  local dir=/run/choutes/pacman-tokens
  if [[ "${CHOUTES_PACMAN_TOKEN:-}" =~ ^[0-9a-f]{64}$ && -f "${dir}/${CHOUTES_PACMAN_TOKEN}" ]]; then
    return 0
  fi
  install -d -m 755 /run/choutes
  install -d -m 700 "${dir}"
  CHOUTES_PACMAN_TOKEN="$(od -An -tx1 -N32 /dev/urandom | tr -d ' \n')"
  install -m 600 /dev/null "${dir}/${CHOUTES_PACMAN_TOKEN}"
  export CHOUTES_PACMAN_TOKEN
  _CHOUTES_TOKEN_FILE="${dir}/${CHOUTES_PACMAN_TOKEN}"
  trap 'rm -f -- "${_CHOUTES_TOKEN_FILE}"' EXIT
}
