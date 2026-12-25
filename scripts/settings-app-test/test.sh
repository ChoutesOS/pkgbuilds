#!/usr/bin/env bash
# Test of Settings (choutes-system-settings), in a container: a ChoutesOS system with
# KDE Plasma and KDE System Settings gets the update the way Software installs it (pacman -Su with
# the one-time key of Software, past the remove guard); KDE System Settings must go, nothing may
# break (kinfocenter, plasma-desktop, plasma-meta keep their dependency), and every way that
# opened System Settings must open Settings. Then Settings draws every page (--selftest).
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
pacman-key --init >/dev/null 2>&1
pacman-key --add "${SRC}/packages/choutes-keyring/choutes.gpg" >/dev/null 2>&1
while IFS=: read -r fpr _; do
  [[ -n "${fpr}" && "${fpr}" != \#* ]] && pacman-key --lsign-key "${fpr}" >/dev/null 2>&1
done < "${SRC}/packages/choutes-keyring/choutes-trusted"
# The GitHub release comes first: right after a publish, packages.choutes.com can serve the old
# database for a while. ChoutesOS has multilib on (choutes-settings needs lib32 packages for Steam and Wine).
grep -q '^\[multilib\]' /etc/pacman.conf || printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> /etc/pacman.conf
cat >> /etc/pacman.conf <<'CONF'

[choutes]
Server = https://github.com/ChoutesOS/packages/releases/download/repo-$arch
Server = https://packages.choutes.com/$arch
CONF
# The system as a ChoutesOS computer has it today: KDE Plasma (with KDE System Settings), the
# ChoutesOS applications and settings (the guards included).
pacman -Syu --noconfirm --needed base-devel cmake extra-cmake-modules plasma-meta kinfocenter kcmutils noto-fonts \
  python-pyqt6 qt6-declarative choutes-app-base choutes-settings >/dev/null
pacman -Q systemsettings kinfocenter plasma-desktop plasma-meta choutes-app-base choutes-settings | tee "${OUT}/before.txt"

# Build Settings from this checkout and offer it in a repository of its own, as packages.choutes.com will.
useradd -m builder
cp -r "${SRC}/packages/choutes-system-settings" /tmp/build
chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -60 /tmp/build.log; exit 1; }
# The ChoutesOS applications of this checkout too (Settings needs that version of choutes-app-base).
cp -r "${SRC}/packages/choutes-apps" /tmp/build-apps
chown -R builder: /tmp/build-apps
runuser -u builder -- bash -c "cd /tmp/build-apps && makepkg --nodeps --force --noconfirm --clean" >/tmp/build-apps.log 2>&1 \
  || { tail -60 /tmp/build-apps.log; exit 1; }
mkdir -p /srv/test-repo
cp /tmp/build/*.pkg.tar.zst /tmp/build-apps/*.pkg.tar.zst /srv/test-repo/
repo-add -q /srv/test-repo/settingstest.db.tar.gz /srv/test-repo/*.pkg.tar.zst
sed -i 's/^\[choutes\]$/[settingstest]\nSigLevel = Optional TrustAll\nServer = file:\/\/\/srv\/test-repo\n\n[choutes]/' /etc/pacman.conf
pacman -Qlp /srv/test-repo/*.pkg.tar.zst | tee "${OUT}/files.txt"

# The update check of Settings > Updates must see everything that the update installs, also a
# package that replaces an installed one (choutes-system-settings replaces systemsettings).
echo "== Settings > Updates sees what the update installs"
runuser -u builder -- python3 - /tmp/build-apps/choutes-apps <<'PY' | tee "${OUT}/check.txt"
import importlib.util, json, sys
from importlib.machinery import SourceFileLoader
loader = SourceFileLoader("choutes_apps", sys.argv[1])
apps = importlib.util.module_from_spec(importlib.util.spec_from_loader("choutes_apps", loader))
loader.exec_module(apps)
found, error = apps.check_updates(full=True)
print(json.dumps([[u["name"], u["old"], u["new"], u.get("kind", "")] for u in found], indent=1))
assert not error, error
assert any(u["name"] == "choutes-system-settings" and u.get("replaces") == "systemsettings" for u in found), \
    "FAIL: the package that replaces systemsettings is not in the list"
print("ok: the replacement is listed")
PY

# The update as Software installs it after a restart (choutes-offline-update): -Su --needed --noconfirm
# with the key of Software. First without the key: the remove guard must stop it, as for anything else.
echo "== without the key of Software"
if /usr/bin/pacman -Syu --needed --noconfirm >"${OUT}/without-key.txt" 2>&1; then
  echo "FAIL: the update went through without the key"; exit 1
fi
tail -5 "${OUT}/without-key.txt"
echo "== with the key of Software"
# shellcheck disable=SC1091
. /usr/lib/choutes/pacman-token.sh
choutes_pacman_token
/usr/bin/pacman -Syu --needed --noconfirm 2>&1 | tee "${OUT}/update.txt"
# pacman -Q also answers with a package that provides the name, so compare the name.
if pacman -Qq systemsettings 2>/dev/null | grep -qx systemsettings; then echo "FAIL: systemsettings is still installed"; exit 1; fi
pacman -Q choutes-system-settings kinfocenter plasma-desktop plasma-meta | tee "${OUT}/after.txt"
echo "== nothing broken"
pacman -Dk | tee "${OUT}/check.txt"
pacman -Qkk choutes-system-settings 2>&1 | tail -1

echo "== the ways that opened System Settings"
test "$(readlink -f /usr/bin/kinfocenter)" = /usr/bin/systemsettings
grep -q '^Name=Settings$' /usr/share/applications/systemsettings.desktop
grep -q '^X-KDE-Shortcuts=Meta+I$' /usr/share/kglobalaccel/systemsettings.desktop
grep -h '^Exec=systemsettings' /usr/share/applications/kcm_*.desktop | sort | uniq -c | sort -rn | head -5
# Which page each call opens (or that it goes to kcmshell6), without a window.
python3 -I - <<'PY'
import importlib.util
from importlib.machinery import SourceFileLoader
loader = SourceFileLoader("ss", "/usr/bin/systemsettings")
spec = importlib.util.spec_from_loader("ss", loader)
ss = importlib.util.module_from_spec(spec)
loader.exec_module(ss)
cases = [
    (["kcm_kscreen"], "systemsettings", ("display", "")),
    (["kcm_pulseaudio"], "systemsettings", ("sound", "")),
    (["kcm_bluetooth"], "systemsettings", ("bluetooth", "")),
    (["kcm_networkmanagement"], "systemsettings", ("network", "")),
    (["kcm_lookandfeel"], "systemsettings", ("personalization", "")),
    (["kscreen"], "systemsettings", ("display", "")),
    (["kcm_keys"], "systemsettings", ("home", "kcm_keys")),
    (["kcm_mouse", "--args", "x"], "systemsettings", ("home", "kcm_mouse")),
    (["--args", "x", "kcm_mouse"], "systemsettings", ("home", "kcm_mouse")),
    (["kcm_kscreen.desktop"], "systemsettings", ("display", "")),
    ([], "kinfocenter", ("about", "")),
    (["kcm_about-distro"], "kinfocenter", ("about", "")),
    (["--page", "time"], "systemsettings", ("time", "")),
    (["--page", "nonsense"], "systemsettings", ("home", "")),
    ([], "systemsettings", ("home", "")),
]
bad = 0
for argv, name, want in cases:
    page, kcm, rest, _ = ss.parse_args(argv, name)
    if "--args" in argv and rest != ["x"]:
        page = "lost --args"
    ok = (page, kcm) == want
    bad += not ok
    print("ok  " if ok else "FAIL", name, " ".join(argv), "->", page, kcm)
missing = [k for k in ss.KCM_PAGES if not ss.kcm_installed(k) and k not in ("kcm_mobile_power", "kcm_mobile_wifi", "kcm_nighttime", "kcm_nightlight")]
print("modules mapped to pages but not installed:", missing)
raise SystemExit(bad)
PY
# Every module that a row of Settings opens: installed or hidden.
grep -ohE 'kcm: "kcm_[A-Za-z0-9_-]+"' /usr/share/choutes/settings/*.qml /usr/share/choutes/settings/pages/*.qml \
  | sed 's/kcm: "//; s/"//' | sort -u | while read -r k; do
    if compgen -G "/usr/lib/qt6/plugins/plasma/kcms/*/${k}.so" >/dev/null; then
      echo "shown  ${k}"; else echo "hidden ${k}"; fi
  done | tee "${OUT}/modules.txt"

echo "== every shown module opens inside Settings (in a Wayland session without a screen)"
pacman -S --noconfirm --needed gdb weston >/dev/null
mkdir -p "${OUT}/modules" /tmp/xdg-builder
chmod 777 "${OUT}/modules"
chown builder /tmp/xdg-builder
chmod 700 /tmp/xdg-builder
runuser -u builder -- env XDG_RUNTIME_DIR=/tmp/xdg-builder \
    weston --backend=headless --renderer=pixman --width=1280 --height=860 --socket=wl-test \
    > /tmp/weston.log 2>&1 &
weston_pid=$!
sleep 3
tail -n 5 /tmp/weston.log
# One program in that session, as the user builder.
cat > /usr/local/bin/run-module <<'SH'
#!/bin/sh
exec runuser -u builder -- env XDG_RUNTIME_DIR=/tmp/xdg-builder WAYLAND_DISPLAY=wl-test QT_QPA_PLATFORM=wayland \
    QT_QUICK_BACKEND=software PYTHONFAULTHANDLER=1 dbus-run-session -- "$@"
SH
chmod 755 /usr/local/bin/run-module
fails=0
for k in $(awk '$1 == "shown" {print $2}' "${OUT}/modules.txt"); do
  timeout 60 run-module systemsettings --selftest-module "${k}" "${OUT}/modules" > "/tmp/${k}.log" 2>&1 || true
  if ! grep -q "^module ${k}: ok" "/tmp/${k}.log"; then
    fails=$((fails + 1))
    { grep -v "dbus-daemon\|portal\|Gtk-WARN\|fuse\|^$" "/tmp/${k}.log" || true; } | tail -n 25
    # Where it stopped, if it crashed.
    { timeout 90 run-module gdb -q -batch -ex run -ex bt --args python3 /usr/bin/systemsettings --selftest-module "${k}" /tmp 2>&1 \
        | grep -A30 "signal SIG" | head -n 40; } || true
  fi
  grep "^module " "/tmp/${k}.log" || echo "module ${k}: no answer"
done
kill "${weston_pid}" || true
# A few pictures into the log, to look at without the artifact.
for k in kcm_users kcm_fonts kcm_clock kcm_keys kcm_notifications kcm_colors kcm_spellchecking kcm_filetypes; do
  [ -f "${OUT}/modules/${k}.png" ] || continue
  QT_QPA_PLATFORM=offscreen python3 -c 'import sys
from PyQt6.QtGui import QGuiApplication, QImage
from PyQt6.QtCore import Qt
app = QGuiApplication([])
img = QImage(sys.argv[1]).scaledToWidth(900, Qt.TransformationMode.SmoothTransformation)
img.save(sys.argv[2], "JPG", 72)' "${OUT}/modules/${k}.png" "/tmp/${k}.jpg" 2>/dev/null || continue
  echo "IMAGE-BEGIN ${k}"; base64 -w 0 "/tmp/${k}.jpg"; echo; echo "IMAGE-END"
done
echo "modules that did not open: ${fails}"
[ "${fails}" = 0 ]

echo "== every page, dark and light"
mkdir -p "${OUT}/pages"
QT_QPA_PLATFORM=offscreen runuser -u builder -- systemsettings --selftest /tmp/pages
cp /tmp/pages/*-dark.png /tmp/pages/*-light.png "${OUT}/pages/"
ls "${OUT}/pages" | wc -l
for k in updates updates-ready updates-working; do
  echo "IMAGE-BEGIN settings-${k}"; base64 -w 0 "/tmp/pages/${k}-dark.png"; echo; echo "IMAGE-END"
done

echo "== Software from this checkout: the update view keeps the applications only"
cp -r "${SRC}/packages/choutes-apps" /tmp/apps-src
chown -R builder: /tmp/apps-src
QT_QPA_PLATFORM=offscreen CHOUTES_APPS_DATA=/tmp/apps-src runuser -u builder -- \
  python3 /tmp/apps-src/choutes-apps --selftest /tmp/apps-shots > /tmp/apps-selftest.log 2>&1 \
  || { tail -20 /tmp/apps-selftest.log; echo "FAIL: the Software check"; exit 1; }
for k in store-updates store-updates-end; do
  [ -f "/tmp/apps-shots/dark/${k}.png" ] || continue
  echo "IMAGE-BEGIN ${k}"; base64 -w 0 "/tmp/apps-shots/dark/${k}.png"; echo; echo "IMAGE-END"
done
echo "ALL OK"
