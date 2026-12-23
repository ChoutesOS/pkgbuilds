#!/usr/bin/env bash
# Test (test branch, never merge): a computer with the published choutes-apps 5.5.17-1, where
# Software does not open, runs "choutes update" (the helper that "choutes update" runs through
# pkexec: /usr/lib/choutes/system-update cli) and gets the published fix from packages.choutes.com.
# Then every window of choutes-apps must load (choutes-apps --selftest).
set -uo pipefail
OUT="$1"; mkdir -p "${OUT}"
REL=https://github.com/ChoutesOS/packages/releases/download/repo-x86_64
APPS="choutes-app-base choutes-store choutes-driver-manager choutes-cleaner choutes-welcome"
cat >> /etc/pacman.conf <<'CONF'
[multilib]
Include = /etc/pacman.d/mirrorlist
[choutes]
SigLevel = Optional TrustAll
Server = https://packages.choutes.com/$arch
CONF
pacman -Syu --noconfirm --needed base sudo curl xorg-server-xvfb ttf-dejavu >"${OUT}/deps.log" 2>&1 || { tail -30 "${OUT}/deps.log"; exit 1; }
pacman -Sl choutes | grep -E " (choutes-app-base|choutes-store|choutes-settings) " | tee "${OUT}/repo-versions.txt"
# The published 5.5.17-1, as on the computers now.
mkdir -p /old && cd /old
for p in ${APPS}; do curl -fsSLO "${REL}/${p}-5.5.17-1-any.pkg.tar.zst" || { echo "download ${p} failed"; exit 1; }; done
cd /
pacman -U --noconfirm /old/*.pkg.tar.zst >"${OUT}/install-old.log" 2>&1 || { tail -40 "${OUT}/install-old.log"; exit 1; }
pacman -S --noconfirm --needed choutes-settings >"${OUT}/install-settings.log" 2>&1 || { tail -40 "${OUT}/install-settings.log"; echo "choutes-settings not installed"; }
pacman -Q ${APPS} choutes-settings 2>&1 | sed 's/^/before: /' | tee -a "${OUT}/summary.txt"
useradd -m wafiq
selftest() {   # selftest NAME: every window of choutes-apps, as a user
  rm -rf "/tmp/st-$1"; install -d -o wafiq "/tmp/st-$1"
  runuser -u wafiq -- env QT_QPA_PLATFORM=offscreen XDG_RUNTIME_DIR="/tmp/st-$1" \
    timeout 600 choutes-apps --selftest "/tmp/st-$1" >"${OUT}/selftest-$1.log" 2>&1
  echo "selftest $1 exit: $?" | tee -a "${OUT}/summary.txt"
  grep -E "is not a type|could not be loaded" "${OUT}/selftest-$1.log" | sort -u | head -12 | tee -a "${OUT}/summary.txt"
}
selftest before
# What "choutes update" runs: choutes-update -> pkexec /usr/lib/choutes/system-update cli.
grep -n "exec choutes-update" /usr/bin/choutes | tee -a "${OUT}/summary.txt"
grep -n "pkexec /usr/lib/choutes/system-update cli" /usr/bin/choutes-update | tee -a "${OUT}/summary.txt"
/usr/lib/choutes/system-update cli >"${OUT}/choutes-update.log" 2>&1
echo "system-update cli exit: $?" | tee -a "${OUT}/summary.txt"
tail -5 "${OUT}/choutes-update.log" | tee -a "${OUT}/summary.txt"
pacman -Q ${APPS} 2>&1 | sed 's/^/after: /' | tee -a "${OUT}/summary.txt"
for f in ChoutesFrame.qml ChoutesNavPane.qml; do
  [[ -f /usr/share/choutes/apps/$f ]] && echo "installed: $f ($(pacman -Qqo /usr/share/choutes/apps/$f))" || echo "missing: $f"
done | tee -a "${OUT}/summary.txt"
selftest after
grep -q "selftest after exit: 0" "${OUT}/summary.txt"
