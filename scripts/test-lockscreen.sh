#!/usr/bin/bash
# Test of the lock screen of choutes-plasma-theme 0.19.4 (test branch only, not merged).
set -u
OUT=/tmp/shots; mkdir -p "$OUT"; chmod 777 "$OUT"
log() { echo; echo "== $*"; }
pacman -Syu --noconfirm --needed git python gtk-update-icon-cache plasma-desktop sddm breeze \
  papirus-icon-theme inter-font ttf-jetbrains-mono ocean-sound-theme kscreenlocker plasma-nm powerdevil \
  mesa dbus zstd curl xorg-server-xvfb xorg-xwd imagemagick xdotool kwin \
  >/tmp/pacman.log 2>&1 || { tail -20 /tmp/pacman.log; exit 1; }
useradd -m builder; mkdir -p /tmp/new; chown -R builder: "$GITHUB_WORKSPACE" /tmp/new
runuser -u builder -- bash -c "cd packages/choutes-plasma-theme && PKGDEST=/tmp/new makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -40 /tmp/build.log; exit 1; }
tail -2 /tmp/build.log
mkdir -p /tmp/old
for f in choutes-wallpapers-5.2.0-1-any.pkg.tar.zst choutes-plasma-theme-0.19.3-1-any.pkg.tar.zst choutes-branding-5.2.0-6-any.pkg.tar.zst; do
  curl -fsSL -o "/tmp/old/$f" "https://github.com/ChoutesOS/packages/releases/download/repo-x86_64/$f" || echo "cannot get $f"
done
log "install the published packages"
pacman -Udd --noconfirm /tmp/old/*.pkg.tar.zst 2>&1 | grep -i "lock screen"
log "update to choutes-plasma-theme 0.19.4"
pacman -Udd --noconfirm /tmp/new/*.pkg.tar.zst 2>&1 | grep -i "lock screen\|error"
L=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
ls $L; grep -c choutesLockLoader $L/LockScreenUi.qml
grep -n '^import\|horizontal-white' $L/ChoutesLock.qml
/usr/lib/choutes/lockscreen-build --check && echo "check: ok"
useradd -m choutes; echo 'choutes:goodpass' | chpasswd
RT=/tmp/rt; mkdir -p $RT; chown choutes: $RT; chmod 700 $RT
Xvfb :5 -screen 0 1920x1080x24 >/tmp/xvfb.log 2>&1 &
sleep 3
G=$(ls /usr/lib/kscreenlocker_greet /usr/libexec/kscreenlocker_greet 2>/dev/null | head -1); echo "greeter: $G"
ls -l /etc/pam.d/kde* 2>&1
run() {  # $1 name, $2 wrong first (1/0)
runuser -u choutes -- env DISPLAY=:5 XDG_RUNTIME_DIR=$RT HOME=/home/choutes QT_QPA_PLATFORM=xcb QT_QUICK_BACKEND=software \
  LIBGL_ALWAYS_SOFTWARE=1 XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true G="$G" N="$1" W="$2" dbus-run-session -- bash -c '
    kwin_x11 >/tmp/kwin-$N.log 2>&1 &
    sleep 4
    timeout 90 "$G" --testing >/tmp/greet-$N.log 2>&1 &
    GP=$!
    sleep 15
    xwd -root -silent | magick xwd:- /tmp/shots/$N.png
    if [ "$W" = 1 ]; then
      xdotool type --delay 60 salahpass; xdotool key Return; sleep 8
      xwd -root -silent | magick xwd:- /tmp/shots/$N-wrong.png
    fi
    xdotool type --delay 60 goodpass; xdotool key Return
    for i in $(seq 1 20); do kill -0 $GP 2>/dev/null || break; sleep 1; done
    if kill -0 $GP 2>/dev/null; then echo "$N: greeter STILL RUNNING after the right password"; xwd -root -silent | magick xwd:- /tmp/shots/$N-after.png; else echo "$N: greeter closed after the right password (unlocked)"; fi
    kill $GP 2>/dev/null; pkill -u choutes kwin_x11; true'
}
run new-right 0
run new 1
/usr/lib/choutes/lockscreen-build --remove; echo "Plasma own lock screen back: $(grep -c choutesLockLoader $L/LockScreenUi.qml)"
run plasma 1
/usr/lib/choutes/lockscreen-build
log "greeter logs"; for f in /tmp/greet-*.log; do echo "-- $f"; grep -v "^$\|dbus-daemon\|portal" $f | tail -15; done
ls -l $OUT
for f in $OUT/*.png; do echo "IMG-BEGIN $f"; magick "$f" -resize 1280x720 -quality 85 jpg:- | base64 -w0; echo; echo "IMG-END"; done
