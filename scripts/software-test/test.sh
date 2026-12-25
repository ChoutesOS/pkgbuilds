#!/usr/bin/env bash
# Test of Software (choutes-apps 5.5.19-6) in an Arch Linux container: builds choutes-apps from
# this checkout, installs it with the real Kirigami and Qt, runs the checks of the Python side of
# Software, and the self-test of the ChoutesOS apps, which draws every screen of Software (dark
# and light, at 1280x720, 1366x768 and 1920x1080) into the output folder.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
pacman -Syu --noconfirm --needed base-devel git python python-pyqt6 qt6-declarative qt6-svg qt6-5compat \
  kirigami breeze-icons papirus-icon-theme noto-fonts flatpak fuse2 squashfs-tools >/dev/null

useradd -m builder
cp -r "${SRC}/packages/choutes-apps" /tmp/build
chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -60 /tmp/build.log; exit 1; }
# The other ChoutesOS packages (branding, Task Manager) are not in this container: install
# without dependency checks. Papirus gives the sample apps their icons, as on ChoutesOS.
pacman -Udd --noconfirm /tmp/build/*.pkg.tar.zst >/dev/null
pacman -Q choutes-app-base choutes-store | tee "${OUT}/versions.txt"
pacman -Ql choutes-store | grep -c '/org/choutes/software/' | sed 's/^/files of Software: /' | tee -a "${OUT}/versions.txt"

status=0
# The Python side of Software, against the installed files.
cp "${SRC}/packages/choutes-apps/test_software_backend.py" /tmp/test_software_backend.py
ln -sf /usr/lib/choutes/apps/choutes-apps /tmp/choutes-apps
ln -sf /usr/share/choutes/apps/software_backend.py /tmp/software_backend.py
QT_QPA_PLATFORM=offscreen python3 /tmp/test_software_backend.py 2>&1 | tee "${OUT}/backend.log" || status=1
grep -q '^all good' "${OUT}/backend.log" || status=1

# Every window, drawn with the real Kirigami.
useradd -m tester
mkdir -p "${OUT}/shots"; chown tester: "${OUT}/shots"
runuser -u tester -- env HOME=/home/tester /usr/lib/choutes/apps/choutes-apps --selftest "${OUT}/shots" \
  >"${OUT}/selftest.log" 2>&1 || status=1
grep -E "problem|Traceback|all windows drawn" "${OUT}/selftest.log" | head -40 || true
exit "${status}"
