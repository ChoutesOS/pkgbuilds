#!/bin/bash
# Plays the system sounds of ChoutesOS (start of the session, sign out and restart, a warning
# notification) into a silent PipeWire output and measures them, for a new account and for
# accounts whose sound settings were changed, before and after the sound fix of the theme.
set -u
src=$1; fail=0
pacman -Sy --noconfirm --needed pipewire pipewire-pulse wireplumber libpulse libcanberra \
  knotifications kconfig plasma-workspace cmake gcc make qt6-base python curl >/dev/null 2>&1 \
  || { echo "packages could not be installed"; exit 1; }

# The published theme package: the system defaults and the ChoutesOS sound theme.
pkg=choutes-plasma-theme-0.21.1-1-any.pkg.tar.zst
curl -sfLo /tmp/$pkg "https://github.com/ChoutesOS/packages/releases/download/repo-x86_64/$pkg" \
  || { echo "theme package could not be downloaded"; exit 1; }
tar -C / -xf /tmp/$pkg etc/xdg/kdeglobals etc/xdg/plasma_workspace.notifyrc usr/share/sounds/choutes
echo "== system defaults"; cat /etc/xdg/plasma_workspace.notifyrc; grep -A2 '^\[Sounds\]' /etc/xdg/kdeglobals
fix=$src/packages/choutes-plasma-theme/choutes-sounds-fix

cmake -S "$src/scripts/system-sounds-test" -B /tmp/ev >/dev/null && make -C /tmp/ev >/dev/null \
  || { echo "test program could not be built"; exit 1; }

install -Dm644 "$src/scripts/system-sounds-test/peak.py" /usr/share/choutes-test/peak.py
export XDG_RUNTIME_DIR=/tmp/run QT_QPA_PLATFORM=offscreen; mkdir -p -m700 $XDG_RUNTIME_DIR
dbus-run-session -- bash "$src/scripts/system-sounds-test/${2:-session.sh}" "$fix"
