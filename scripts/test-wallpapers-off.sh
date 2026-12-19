#!/usr/bin/bash
# Test of choutes-wallpapers 5.2.0 + choutes-plasma-theme 0.19.1 (test branch only, not merged).
set -u
OUT=/tmp/shots; mkdir -p "$OUT"; chmod 777 "$OUT"
log() { echo "== $*"; }
pacman -Syu --noconfirm --needed git python gtk-update-icon-cache plasma-desktop spectacle sddm \
  breeze papirus-icon-theme inter-font ttf-jetbrains-mono ocean-sound-theme konsole kscreenlocker \
  mesa xorg-xwayland dbus python-gobject zstd curl >/tmp/pacman.log 2>&1 || { tail -20 /tmp/pacman.log; exit 1; }
useradd -m builder; mkdir -p /tmp/new; chown -R builder: "$GITHUB_WORKSPACE" /tmp/new
for p in choutes-wallpapers choutes-plasma-theme; do
  runuser -u builder -- bash -c "cd packages/$p && PKGDEST=/tmp/new makepkg --nodeps --force --noconfirm --clean" >/tmp/build-$p.log 2>&1 \
    || { tail -30 /tmp/build-$p.log; exit 1; }
  tail -2 /tmp/build-$p.log
done
ls -l /tmp/new
log "contents of the new wallpapers package"; tar -tf /tmp/new/choutes-wallpapers-5.2.0-1-any.pkg.tar.zst
mkdir -p /tmp/old
for f in choutes-wallpapers-5.1.0-7-any.pkg.tar.zst choutes-plasma-theme-0.19.0-2-any.pkg.tar.zst choutes-branding-5.2.0-6-any.pkg.tar.zst; do
  curl -fsSL -o "/tmp/old/$f" "https://packages.choutes.com/x86_64/$f" || curl -fsSL -o "/tmp/old/$f" "https://github.com/ChoutesOS/packages/releases/download/repo-x86_64/$f" || echo "cannot get $f"
done
ls -l /tmp/old
pacman -Udd --noconfirm /tmp/old/*.pkg.tar.zst >/tmp/old-install.log 2>&1 || tail -20 /tmp/old-install.log
useradd -m wafiq
RT=/tmp/rt; mkdir -p $RT; chown wafiq: $RT; chmod 700 $RT

session() {   # session NAME: start Plasma as wafiq, take screenshots, stop
  local name="$1"
  runuser -u wafiq -- env XDG_RUNTIME_DIR=$RT HOME=/home/wafiq KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 \
    QT_QUICK_BACKEND=software LIBGL_ALWAYS_SOFTWARE=1 XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE \
    dbus-run-session -- bash -c "
      kwin_wayland --virtual --no-lockscreen --width 1600 --height 900 --socket wayland-9 >/tmp/kwin-$name.log 2>&1 &
      sleep 6
      export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
      /usr/bin/kactivitymanagerd >/dev/null 2>&1 &
      sleep 2
      plasmashell --no-respawn >/tmp/plasma-$name.log 2>&1 &
      sleep 35
      spectacle -b -n -f -o $OUT/desktop-$name.png >/tmp/spectacle-$name.log 2>&1
      if [ $name = after ]; then
        /usr/lib/kscreenlocker_greet --testing >/tmp/lock.log 2>&1 &
        sleep 12
        spectacle -b -n -f -o $OUT/lockscreen-after.png >>/tmp/spectacle-$name.log 2>&1
        kill %3 2>/dev/null; pkill -f kscreenlocker_greet
        sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/choutes >/tmp/sddm.log 2>&1 &
        sleep 12
        spectacle -b -n -f -o $OUT/sddm-after.png >>/tmp/spectacle-$name.log 2>&1
        pkill -f sddm-greeter
      fi
      pkill plasmashell; sleep 2; pkill kwin_wayland; true
    "
  log "wallpaper settings of wafiq ($name)"
  grep -A3 -E '^\[Containments\]\[[0-9]+\]\[Wallpaper\]|wallpaperplugin=' /home/wafiq/.config/plasma-org.kde.plasma.desktop-appletsrc 2>/dev/null | head -30
  grep -A2 '^\[Updates\]' /home/wafiq/.config/plasmashellrc 2>/dev/null | cut -c1-400
  tail -5 /tmp/plasma-$name.log; tail -3 /tmp/spectacle-$name.log
}
log "BEFORE: ChoutesOS 2026.12.19 as published (wallpapers 5.1.0-7, theme 0.19.0-2)"
session before
log "update to the new packages"
pacman -Udd --noconfirm /tmp/new/*.pkg.tar.zst 2>&1 | tail -15
log "files left in /usr/share/wallpapers and /usr/share/backgrounds"; ls -la /usr/share/wallpapers /usr/share/backgrounds 2>&1
grep -rn "Wallpaper\|Image=" /usr/share/plasma/look-and-feel/org.choutes*/contents/defaults /etc/xdg/kscreenlockerrc
session after
log "NEW USER (fresh home)"
userdel -r wafiq 2>/dev/null; useradd -m wafiq; chown wafiq: $RT
session newuser
log "user with own wallpaper stays"
cp /usr/share/sddm/themes/choutes/background.jpg /home/wafiq/mine.jpg; chown wafiq: /home/wafiq/mine.jpg
python3 - <<'PY'
import re
p="/home/wafiq/.config/plasma-org.kde.plasma.desktop-appletsrc"; t=open(p).read()
t=re.sub(r"wallpaperplugin=org.kde.color","wallpaperplugin=org.kde.image",t)
t+="\n[Containments][1][Wallpaper][org.kde.image][General]\nImage=file:///home/wafiq/mine.jpg\n"
open(p,"w").write(t)
q="/home/wafiq/.config/plasmashellrc"; s=open(q).read()
s=s.replace(",/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-wallpapers-off.js","").replace("/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-wallpapers-off.js,","")
open(q,"w").write(s)
PY
session ownpicture
ls -l $OUT
