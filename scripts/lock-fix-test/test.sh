#!/usr/bin/env bash
# Test of the ChoutesOS login and lock screens (choutes-plasma-theme) after the fixes of
# 22 December 2026: pictures of the real SDDM greeter (test mode) with real accounts, of the
# login theme in each state (wrong password, larger text, other user) at two screen sizes, and
# of the lock screen with a music player whose album picture is on the web. Test branch only.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -uo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}/shots"; chmod 777 "${OUT}/shots"
P=/usr/bin/pacman
pacman-key --init >/dev/null 2>&1
pacman-key --add "${SRC}/packages/choutes-keyring/choutes.gpg" >/dev/null 2>&1
while IFS=: read -r fpr _; do
  [[ -n "${fpr}" && "${fpr}" != \#* ]] && pacman-key --lsign-key "${fpr}" >/dev/null 2>&1
done < "${SRC}/packages/choutes-keyring/choutes-trusted"
cat >> /etc/pacman.conf <<'CONF'

[multilib]
Include = /etc/pacman.d/mirrorlist

[choutes]
Server = https://packages.choutes.com/$arch
Server = https://github.com/ChoutesOS/packages/releases/download/repo-$arch
CONF
${P} -Syu --noconfirm --needed base-devel git choutes-plasma-theme sddm plasma-desktop kscreenlocker \
  xorg-server-xvfb xorg-xwd imagemagick xdotool mesa dbus python-dbus python-gobject inter-font >/tmp/install.log 2>&1 \
  || { tail -40 /tmp/install.log; exit 1; }
${P} -Q choutes-plasma-theme sddm plasma-workspace kscreenlocker qt6-declarative | tee "${OUT}/versions.txt"

useradd -m builder
cp -r "${SRC}/packages/choutes-plasma-theme" /tmp/build && chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -60 /tmp/build.log; exit 1; }
${P} -U --noconfirm /tmp/build/choutes-plasma-theme-*.pkg.tar.zst 2>&1 | tail -5
${P} -Q choutes-plasma-theme | tee -a "${OUT}/versions.txt"

useradd -m -s /bin/bash -c Choutes choutes; echo 'choutes:goodpass' | chpasswd
useradd -m -s /bin/bash -c Wafiq wafiq
getent passwd choutes wafiq

shot() { DISPLAY=$1 xwd -root -silent | magick xwd:- "${OUT}/shots/$2.png"; }

# 1. The real greeter of SDDM in test mode (the accounts of this computer).
Xvfb :5 -screen 0 1920x1080x24 >/tmp/xvfb5.log 2>&1 & sleep 3
( cd /tmp && DISPLAY=:5 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 timeout 60 sddm-greeter-qt6 --test-mode \
    --theme /usr/share/sddm/themes/choutes >/tmp/greeter.log 2>&1 & )
sleep 14; shot :5 greeter-start
DISPLAY=:5 xdotool type --delay 50 salahpass; DISPLAY=:5 xdotool key Return; sleep 5; shot :5 greeter-wrong
pkill -f sddm-greeter-qt6; sleep 1
echo "-- greeter log"; grep -v '^$' /tmp/greeter.log | grep -iv "dbus\|portal" | tail -25

# 2. The login theme in each state, with two accounts (stand-in for SDDM: harness.qml).
Q=/usr/lib/qt6/bin/qml
state() {  # display name args...
  local d=$1 n=$2; shift 2
  DISPLAY=$d QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 timeout 20 $Q "${SRC}/scripts/lock-fix-test/harness.qml" -- "$@" >"/tmp/h-$n.log" 2>&1 &
  sleep 7; shot "$d" "$n"; sleep 0.3; pkill -f harness.qml; sleep 1
  grep -i "state set\|error\|warn\|LOAD" "/tmp/h-$n.log" | head -8
}
state :5 login normal
state :5 login-failed failed
state :5 login-large large
state :5 login-large-failed large failed
state :5 login-other other
state :5 login-late late
state :5 login-other-pick-failed other pick failed
Xvfb :6 -screen 0 1366x768x24 >/tmp/xvfb6.log 2>&1 & sleep 3
state :6 small-failed failed
state :6 small-large-failed large failed

# 3. The lock screen with a music player whose picture is on the web (like Spotify).
RT=/tmp/rt; mkdir -p $RT; chown choutes: $RT; chmod 700 $RT
G=$(ls /usr/lib/kscreenlocker_greet /usr/libexec/kscreenlocker_greet 2>/dev/null | head -1); echo "greeter: $G"
ART="https://avatars.githubusercontent.com/u/9919?s=300&v=4"
runuser -u choutes -- env DISPLAY=:5 XDG_RUNTIME_DIR=$RT HOME=/home/choutes QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 \
  XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true G="$G" ART="$ART" SRC="$SRC" OUT="$OUT" dbus-run-session -- bash -c '
    python3 "$SRC/scripts/lock-fix-test/mpris.py" "$ART" >/tmp/mpris.log 2>&1 &
    /usr/lib/choutes/lock-notify >/tmp/lock-notify.log 2>&1 &
    sleep 8
    echo "album pictures kept:"; ls -l ~/.cache/choutes/lock-art/ 2>&1
    echo "md5 of the address: $(printf %s "$ART" | md5sum)"
    timeout 60 "$G" --testing >/tmp/lockgreet.log 2>&1 &
    sleep 18
    xwd -root -silent | magick xwd:- "$OUT/shots/lock-music.png"
    xdotool type --delay 50 salahpass; xdotool key Return; sleep 6
    xwd -root -silent | magick xwd:- "$OUT/shots/lock-wrong.png"
    pkill -f kscreenlocker_greet; true'
echo "-- lock greeter log"; grep -iv "dbus\|portal\|^$" /tmp/lockgreet.log | tail -25
echo "-- lock-notify log"; cat /tmp/lock-notify.log; cat /tmp/mpris.log

ls -l "${OUT}/shots"
for f in "${OUT}"/shots/*.png; do echo "IMG-BEGIN $(basename "$f")"; magick "$f" -resize 1280x -quality 82 jpg:- | base64 -w0; echo; echo "IMG-END"; done
