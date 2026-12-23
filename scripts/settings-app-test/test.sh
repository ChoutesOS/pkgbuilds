#!/usr/bin/env bash
# Test of Settings (choutes-system-settings), in an Arch Linux container: a ChoutesOS system with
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
mkdir -p /srv/test-repo
cp /tmp/build/*.pkg.tar.zst /srv/test-repo/
repo-add -q /srv/test-repo/settingstest.db.tar.gz /srv/test-repo/*.pkg.tar.zst
sed -i 's/^\[choutes\]$/[settingstest]\nSigLevel = Optional TrustAll\nServer = file:\/\/\/srv\/test-repo\n\n[choutes]/' /etc/pacman.conf
pacman -Qlp /srv/test-repo/*.pkg.tar.zst | tee "${OUT}/files.txt"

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

echo "== every shown module opens inside Settings (in a KWin Wayland session without a screen)"
pacman -S --noconfirm --needed gdb >/dev/null
# A copy without the file capabilities of kwin_wayland, which a container does not allow.
ls -l "$(command -v kwin_wayland)" || true
cat "$(command -v kwin_wayland)" > /tmp/kwin-test
chmod 755 /tmp/kwin-test
ls -l /tmp/kwin-test
mkdir -p "${OUT}/modules" /tmp/xdg-builder
chmod 777 "${OUT}/modules"
chown builder /tmp/xdg-builder
chmod 700 /tmp/xdg-builder
# Does KWin start at all here?
set +e
runuser -u builder -- env XDG_RUNTIME_DIR=/tmp/xdg-builder /tmp/kwin-test --version; echo "rc=$?"
timeout 40 runuser -u builder -- env XDG_RUNTIME_DIR=/tmp/xdg-builder KWIN_COMPOSE=Q QT_QUICK_BACKEND=software \
    dbus-run-session -- /tmp/kwin-test --virtual --no-lockscreen --no-global-shortcuts --socket wl-probe \
    --exit-with-session "env QT_QPA_PLATFORM=wayland systemsettings --selftest-module kcm_mouse /tmp" 2>&1 | tail -n 40
echo "rc=${PIPESTATUS[0]}"
set -e
fails=0
for k in $(awk '$1 == "shown" {print $2}' "${OUT}/modules.txt"); do
  timeout 90 runuser -u builder -- env XDG_RUNTIME_DIR=/tmp/xdg-builder KWIN_COMPOSE=Q \
      QT_QUICK_BACKEND=software PYTHONFAULTHANDLER=1 dbus-run-session -- \
      /tmp/kwin-test --virtual --no-lockscreen --no-global-shortcuts --width 1280 --height 860 \
      --socket "wl-${k}" --exit-with-session \
      "env QT_QPA_PLATFORM=wayland systemsettings --selftest-module ${k} ${OUT}/modules" \
      > "/tmp/${k}.log" 2>&1 || true
  if ! grep -q "^module ${k}: ok" "/tmp/${k}.log"; then
    fails=$((fails + 1))
    if [ "${fails}" = 1 ]; then head -n 80 "/tmp/${k}.log"; fi
    { grep -v "dbus-daemon\|portal\|Gtk-WARN\|fuse\|^$" "/tmp/${k}.log" || true; } | tail -n 25
    # Where it stopped, if it crashed.
    timeout 90 runuser -u builder -- env XDG_RUNTIME_DIR=/tmp/xdg-builder KWIN_COMPOSE=Q \
        QT_QUICK_BACKEND=software dbus-run-session -- \
        /tmp/kwin-test --virtual --no-lockscreen --no-global-shortcuts --socket "wl-gdb-${k}" --exit-with-session \
        "env QT_QPA_PLATFORM=wayland gdb -q -batch -ex run -ex bt --args python3 /usr/bin/systemsettings --selftest-module ${k} /tmp" \
        2>&1 | grep -A30 "^Thread\|signal SIG\|^#[0-9]" | head -n 40 || true
  fi
  grep "^module " "/tmp/${k}.log" || echo "module ${k}: no answer"
done
echo "modules that did not open: ${fails}"
[ "${fails}" = 0 ]

echo "== every page, dark and light"
mkdir -p "${OUT}/pages"
QT_QPA_PLATFORM=offscreen runuser -u builder -- systemsettings --selftest /tmp/pages
cp /tmp/pages/*-dark.png /tmp/pages/*-light.png "${OUT}/pages/"
ls "${OUT}/pages" | wc -l
echo "ALL OK"
