#!/bin/bash
# Test of the system package list with the real pacman (test branch, never merge).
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
pacman -S --noconfirm --needed cowsay kscreen kate print-manager pavucontrol picom fastfetch >/dev/null
fails=0
list=/usr/share/choutes/system-packages
grep -qE '^(lxqt-|openbox$|picom$|pavucontrol$)' "$list" && { echo "FAIL old names in list"; fails=1; }
for n in plasma-desktop kwin choutes-settings kate print-manager helium-browser-bin; do grep -qx "$n" "$list" || { echo "FAIL $n not in list"; fails=1; }; done
grep -qx discord "$list" && { echo "FAIL discord in list"; fails=1; }
check() {   # check NAME WANT(ok|refused)
  local text; text="$(CHOUTES_INHIBITED=1 /usr/lib/choutes/system-update remove "$1" 2>&1)"; local rc=$?
  echo "--- remove $1 (rc $rc)"; echo "${text}" | tail -n 4
  case "$2" in
    ok) [[ $rc == 0 ]] && ! pacman -Q "$1" >/dev/null 2>&1 || { echo "FAIL $1"; fails=1; } ;;
    refused) [[ $rc != 0 && "${text}" == *"is a part of ChoutesOS"* && "${text}" != *"Restore point"* ]] && pacman -Q "$1" >/dev/null || { echo "FAIL $1"; fails=1; } ;;
  esac
}
check glibc refused
check kscreen refused
check kate refused
check print-manager refused
check fastfetch refused
check pavucontrol ok
check picom ok
check cowsay ok
echo "--- python check"
python3 - <<'PY' || fails=1
import importlib.machinery, importlib.util, sys
loader = importlib.machinery.SourceFileLoader("ca", "/usr/lib/choutes/apps/choutes-apps")
spec = importlib.util.spec_from_loader("ca", loader); m = importlib.util.module_from_spec(spec)
try:
    loader.exec_module(m)
except SystemExit:
    pass
bad = 0
for n, want in [("kate", True), ("print-manager", True), ("plasma-desktop", True), ("pavucontrol", False),
                ("lxqt-panel", False), ("discord", False), ("steam", False), ("plasma6-wallpapers-smart-video-wallpaper-reborn", False)]:
    got = m.is_system_package(n); print(n, got)
    if got != want: print("FAIL python", n); bad = 1
sys.exit(bad)
PY
pacman -Udd --noconfirm /work/out/choutes-settings-*.pkg.tar.zst >/dev/null 2>&1 || echo "install of choutes-settings had errors"
/usr/bin/pacman -S --noconfirm --needed hello >/dev/null 2>&1 || true
echo "--- choutes list"; runuser -u builder -- choutes list
runuser -u builder -- choutes list | grep -qx '  kate' && { echo "FAIL list shows kate"; fails=1; }
(( fails )) && { echo "RESULT: FAIL"; exit 1; }
echo "RESULT: OK"
