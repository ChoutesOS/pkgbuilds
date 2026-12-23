#!/bin/bash
# Test of choutes remove with the real pacman (test branch, never merge).
set -u
src="$1"; out="$2"; mkdir -p "$out"
exec > >(tee "$out/log.txt") 2>&1
pacman -Syu --noconfirm --needed base-devel git python >/dev/null
useradd -m builder
cp -r "$src" /work && chown -R builder: /work
for d in choutes-apps choutes-settings; do
  runuser -u builder -- bash -c "cd /work/packages/$d && PKGDEST=/work/out makepkg --nodeps --force --noconfirm --clean" >/dev/null 2>&1 \
    || { echo "BUILD FAILED $d"; runuser -u builder -- bash -c "cd /work/packages/$d && makepkg --nodeps --force --noconfirm --verifysource" ; exit 1; }
done
ls /work/out
pacman -Udd --noconfirm /work/out/choutes-app-base-*.pkg.tar.zst /work/out/choutes-store-*.pkg.tar.zst >/dev/null 2>&1 || echo "install of app-base/store had errors"
pacman -S --noconfirm --needed cowsay kscreen python-pip >/dev/null
fails=0
check() {   # check NAME WANT(ok|refused|missing)
  local text; text="$(CHOUTES_INHIBITED=1 /usr/lib/choutes/system-update remove "$1" 2>&1)"; local rc=$?
  echo "--- remove $1 (rc $rc)"; echo "${text}" | tail -n 4
  case "$2" in
    ok) [[ $rc == 0 ]] && ! pacman -Q "$1" >/dev/null 2>&1 || { echo "FAIL $1"; fails=1; } ;;
    refused) [[ $rc != 0 && "${text}" == *"is a part of ChoutesOS"* && "${text}" != *"Restore point"* ]] && pacman -Q "$1" >/dev/null || { echo "FAIL $1"; fails=1; } ;;
    missing) [[ $rc != 0 && "${text}" == *"is not installed"* ]] || { echo "FAIL $1"; fails=1; } ;;
  esac
}
check kscreen refused
check cowsay ok
check python-pip ok
check plasma6-wallpapers-smart-video-wallpaper-reborn missing
check glibc refused
pacman -Udd --noconfirm /work/out/choutes-settings-*.pkg.tar.zst >/dev/null 2>&1 || echo "install of choutes-settings had errors"
pacman -S --noconfirm --needed hello >/dev/null 2>&1 || /usr/bin/pacman -S --noconfirm --needed hello >/dev/null 2>&1 || true
echo "--- choutes list"; runuser -u builder -- choutes list
runuser -u builder -- choutes list | grep -qx '  kscreen' && { echo "FAIL list shows kscreen"; fails=1; }
echo "--- choutes remove org.gimp.GIMP"; runuser -u builder -- choutes remove org.gimp.GIMP -y
(( fails )) && { echo "RESULT: FAIL"; exit 1; }
echo "RESULT: OK"
