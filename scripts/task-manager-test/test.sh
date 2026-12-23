#!/usr/bin/env bash
# Test of the Task Manager of ChoutesOS (choutes-task-manager, replaces Mission Center) in an Arch
# Linux container: builds it from this checkout and installs it, checks the parts of choutes-apps and
# choutes-settings that change with it, starts it the way Ctrl+Shift+Esc does, and takes a picture of
# every page in ChoutesOS Dark and Light. Pictures are also printed in the log as base64.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
pacman -Syu --noconfirm --needed base-devel git cmake extra-cmake-modules ninja gettext qt6-base qt6-declarative \
  ki18n kdbusaddons kconfig kwindowsystem kirigami qqc2-desktop-style plasma-integration breeze breeze-icons \
  inter-font polkit hicolor-icon-theme xorg-server-xvfb xdotool imagemagick dbus noto-fonts desktop-file-utils \
  python flatpak >/dev/null
pacman -S --noconfirm --needed kwin-x11 >/dev/null 2>&1 || pacman -S --noconfirm --needed kwin >/dev/null 2>&1 || true
{ pacman -Q qt6-declarative kirigami; } | tee "${OUT}/versions.txt"
status=0

useradd -m builder
for p in choutes-task-manager choutes-apps choutes-settings; do
  cp -r "${SRC}/packages/${p}" "/tmp/build-${p}"
  chown -R builder: "/tmp/build-${p}"
  runuser -u builder -- bash -c "cd /tmp/build-${p} && makepkg --nodeps --force --noconfirm --clean" >"/tmp/build-${p}.log" 2>&1 \
    || { tail -80 "/tmp/build-${p}.log"; echo "FAIL: build ${p}"; exit 1; }
done
tm=$(ls /tmp/build-choutes-task-manager/choutes-task-manager-[0-9]*.pkg.tar.zst)
base=$(ls /tmp/build-choutes-apps/choutes-app-base-*.pkg.tar.zst)
store=$(ls /tmp/build-choutes-apps/choutes-store-*.pkg.tar.zst)
settings=$(ls /tmp/build-choutes-settings/choutes-settings-*.pkg.tar.zst)
for f in "${tm}" "${base}" "${store}" "${settings}"; do basename "${f}"; done | tee -a "${OUT}/versions.txt"
bsdtar -tf "${tm}" | grep -v '^\.' | tee "${OUT}/files.txt"
pacman -U --noconfirm "${tm}" >/dev/null
desktop-file-validate /usr/share/applications/org.choutes.taskmanager.desktop | tee "${OUT}/desktop-file.txt"

# choutes-app-base: depends on the new package, Ctrl+Shift+Esc starts it; no Mission Center left.
bsdtar -xOf "${base}" .PKGINFO | grep -x 'depend = choutes-task-manager' || { echo "FAIL: app-base does not depend on it"; status=1; }
mkdir -p /tmp/base && bsdtar -xf "${base}" -C /tmp/base usr/lib/choutes/task-manager usr/share/applications/choutes-task-manager.desktop usr/lib/choutes/apps/choutes-apps
grep -x 'X-KDE-Shortcuts=Ctrl+Shift+Esc' /tmp/base/usr/share/applications/choutes-task-manager.desktop
if grep -rIl -i missioncenter /tmp/base; then echo "FAIL: Mission Center still in choutes-app-base"; status=1; fi
install -Dm755 /tmp/base/usr/lib/choutes/task-manager /usr/lib/choutes/task-manager
mkdir -p /tmp/set && bsdtar -xf "${settings}" -C /tmp/set usr/lib/choutes/default-apps usr/bin/choutes 2>/dev/null || bsdtar -xf "${settings}" -C /tmp/set
python3 -I "${SRC}/scripts/task-manager-test/retire.py" /tmp/set/usr/lib/choutes/default-apps | tee "${OUT}/retire.txt" || { echo "FAIL: retire"; status=1; }

# Pictures of every page.
Xvfb :9 -screen 0 1360x860x24 >/dev/null 2>&1 &
sleep 2
useradd -m -s /bin/bash wafiq
U=/home/wafiq
mkdir -p /tmp/rt && chown wafiq: /tmp/rt && chmod 700 /tmp/rt
mkdir -p /tmp/schemes /tmp/shots && chown wafiq: /tmp/shots
cp "${SRC}/packages/choutes-plasma-theme/ChoutesLight.colors" /tmp/schemes/
bsdtar -xOf "${SRC}/packages/choutes-plasma-theme/choutes-plasma-theme-assets-0.7.0.tar.gz" \
  assets/usr/share/color-schemes/ChoutesDark.colors > /tmp/schemes/ChoutesDark.colors
chmod -R a+r /tmp/schemes
names=(processes performance startup users details services settings)
for scheme in ChoutesDark ChoutesLight; do
  timeout 400 runuser -u wafiq -- env HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt SCHEME="${scheme}" NAMES="${names[*]}" \
    dbus-run-session -- bash -c '
    set -u
    mkdir -p ~/.config/choutes && cp "/tmp/schemes/${SCHEME}.colors" ~/.config/kdeglobals
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    kwriteconfig6 --file kdeglobals --group Icons --key Theme breeze
    export QT_QPA_PLATFORMTHEME=kde QT_QPA_PLATFORM=xcb QT_QUICK_CONTROLS_STYLE=org.kde.desktop QT_FORCE_STDERR_LOGGING=1
    if command -v kwin_x11 >/dev/null; then LIBGL_ALWAYS_SOFTWARE=1 kwin_x11 --replace >/tmp/shots/kwin-${SCHEME}.log 2>&1 & sleep 5; fi
    i=0
    for name in ${NAMES}; do
      printf "[TaskManager]\nstartPage=%s\nnavOpen=true\nspeed=normal\n" "$i" > ~/.config/choutes/choutes-task-manager.conf
      /usr/lib/choutes/task-manager > "/tmp/shots/${SCHEME}-${name}.log" 2>&1 &
      pid=$!
      for t in $(seq 1 40); do
        w=$(xdotool search --onlyvisible --name "Task Manager" 2>/dev/null | head -n1); [ -n "$w" ] && break; sleep 0.25
      done
      [ -n "${w:-}" ] || { echo "no window for ${name}"; cat "/tmp/shots/${SCHEME}-${name}.log"; kill $pid; i=$((i+1)); continue; }
      xdotool windowmove "$w" 40 30 windowsize "$w" 1180 760 windowactivate "$w" 2>/dev/null || true
      # a second Ctrl+Shift+Esc only brings this window forward
      if [ "$name" = processes ]; then
        /usr/lib/choutes/task-manager >/dev/null 2>&1; n=$(xdotool search --onlyvisible --name "Task Manager" | wc -l)
        echo "windows after a second start: $n"
      fi
      sleep 4
      import -window root -crop 1280x820+0+0 "/tmp/shots/${SCHEME}-${name}.png"
      kill $pid; wait $pid 2>/dev/null
      i=$((i+1))
    done
    echo "pictures done"
  ' 2>&1 | tee "/tmp/shots/${scheme}-run.log" || true
  grep -q "pictures done" "/tmp/shots/${scheme}-run.log" || { echo "FAIL: ${scheme} run"; status=1; }
  grep -q "windows after a second start: 1" "/tmp/shots/${scheme}-run.log" || { echo "FAIL: second start opened another window"; status=1; }
done
for f in /tmp/shots/*.log; do
  if grep -E "qrc:|file:///.*\.qml|is not a type|is not installed|ReferenceError|TypeError" "${f}" | grep -v "^$"; then
    echo "QML messages in $(basename "${f}")"; [[ "$(basename "${f}")" == kwin-* ]] || status=1
  fi
done
for f in /tmp/shots/*.png; do
  name="$(basename "${f}" .png)"
  magick "${f}" -quality 85 "/tmp/${name}.jpg"
  cp "/tmp/${name}.jpg" "${OUT}/"
  echo "=== BEGIN ${name}.jpg"; base64 -w 0 "/tmp/${name}.jpg"; echo; echo "=== END"
done
cp /tmp/shots/*.log "${OUT}/" 2>/dev/null || true
ls -l "${OUT}"
exit ${status}
