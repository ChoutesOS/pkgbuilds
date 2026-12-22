#!/usr/bin/bash
# Builds choutes-apps with makepkg in an Arch Linux container, then runs the package check of the
# applications (choutes-apps --selftest: every window drawn without a display, QML warnings fail),
# and prints the Updates page of Software (with the Secure Boot card) as base64 PNG.
#   qml-test.sh /src   (the repository)
set -euo pipefail
pacman -Sy --noconfirm --needed base-devel python-pyqt6 qt6-declarative qt6-svg qt6-5compat kirigami ttf-dejavu inter-font \
  ttf-jetbrains-mono >/dev/null 2>&1 || pacman -Sy --noconfirm --needed base-devel python-pyqt6 qt6-declarative qt6-svg kirigami ttf-dejavu >/dev/null
useradd -m b 2>/dev/null || true
cp -r /src/packages/choutes-apps /home/b/apps; chown -R b /home/b/apps
su b -c 'cd /home/b/apps && makepkg -d --nocheck >/tmp/makepkg.log 2>&1' || { tail -40 /tmp/makepkg.log; exit 1; }
echo "built: $(ls /home/b/apps/*.pkg.tar.zst | xargs -n1 basename | tr '\n' ' ')"
mkdir -p /x; for p in /home/b/apps/*.pkg.tar.zst; do bsdtar -xf "$p" -C /x; done
for f in /x/usr/lib/choutes/secure-boot /x/usr/lib/choutes/grub-image /x/usr/share/libalpm/hooks/95-choutes-secure-boot.hook \
         /x/usr/share/polkit-1/actions/org.choutes.secure-boot.policy; do
  [[ -e "$f" ]] && echo "in the package: ${f#/x}" || { echo "missing in the package: ${f#/x}"; exit 1; }
done
# Secure Boot belongs to Software (choutes-store) since 5.5.3.
store="$(ls /home/b/apps/choutes-store-*.pkg.tar.zst)"
for f in usr/lib/choutes/secure-boot usr/share/choutes/apps/SecureBootCard.qml usr/share/libalpm/hooks/95-choutes-secure-boot.hook; do
  bsdtar -tf "$store" | grep -qx "$f" && echo "in choutes-store: $f" || { echo "not in choutes-store: $f"; exit 1; }
done
prog=/x/usr/lib/choutes/apps/choutes-apps
rc=0
CHOUTES_APPS_DATA=/x/usr/share/choutes/apps timeout 600 python "$prog" --selftest /tmp/st || rc=$?
for f in /tmp/st/*/store-updates.png; do echo "PNG $f"; base64 -w0 "$f"; echo; done
exit $rc
