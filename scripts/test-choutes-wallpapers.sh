#!/usr/bin/bash
# Test of choutes-wallpapers 5.2.0 + choutes-plasma-theme 0.19.1 (test branch only, not merged).
set -u
OUT=/tmp/shots; mkdir -p "$OUT"; chmod 777 "$OUT"
log() { echo; echo "== $*"; }
pacman -Syu --noconfirm --needed git python gtk-update-icon-cache plasma-desktop sddm breeze \
  plasma-workspace-wallpapers papirus-icon-theme inter-font ttf-jetbrains-mono ocean-sound-theme konsole \
  kscreenlocker mesa dbus python-gobject zstd curl xorg-server-xvfb xorg-xwd imagemagick \
  >/tmp/pacman.log 2>&1 || { tail -20 /tmp/pacman.log; exit 1; }
useradd -m builder; mkdir -p /tmp/new; chown -R builder: "$GITHUB_WORKSPACE" /tmp/new
for p in choutes-wallpapers choutes-plasma-theme; do
  runuser -u builder -- bash -c "cd packages/$p && PKGDEST=/tmp/new makepkg --nodeps --force --noconfirm --clean" >/tmp/build-$p.log 2>&1 \
    || { tail -40 /tmp/build-$p.log; exit 1; }
  tail -2 /tmp/build-$p.log
done
ls -l /tmp/new
log "new wallpapers package (top folders)"; tar -tf /tmp/new/choutes-wallpapers-5.2.0-1-any.pkg.tar.zst | grep -E '^usr/share/wallpapers/[^/]+/$|libalpm|lib/choutes|licenses|doc/'
log "stock wallpapers and their owners before the update"
for d in /usr/share/wallpapers/*/; do printf '%s  %s\n' "$(basename "$d")" "$(pacman -Qqo "$d" 2>/dev/null | tr '\n' ' ')"; done
mkdir -p /tmp/old
for f in choutes-wallpapers-5.1.0-7-any.pkg.tar.zst choutes-plasma-theme-0.19.0-2-any.pkg.tar.zst choutes-branding-5.2.0-6-any.pkg.tar.zst; do
  curl -fsSL -o "/tmp/old/$f" "https://github.com/ChoutesOS/packages/releases/download/repo-x86_64/$f" || echo "cannot get $f"
done
log "install ChoutesOS 2026.12.19 packages as published"
pacman -Udd --noconfirm /tmp/old/*.pkg.tar.zst >/tmp/old-install.log 2>&1 || tail -20 /tmp/old-install.log
ls /usr/share/wallpapers
log "update to the new packages"
pacman -Udd --noconfirm /tmp/new/*.pkg.tar.zst 2>&1 | tail -25
log "left in /usr/share/wallpapers"; ls -la /usr/share/wallpapers; ls /usr/share/backgrounds 2>&1
log "a user's own folder stays"
mkdir -p /usr/share/wallpapers/MyOwn; pacman -Udd --noconfirm /tmp/new/choutes-wallpapers-*.pkg.tar.zst >/dev/null 2>&1
pacman -S --noconfirm breeze >/dev/null 2>&1; ls /usr/share/wallpapers
log "integrity"; pacman -Qkk choutes-wallpapers choutes-plasma-theme 2>&1 | tail -5
log "defaults"; grep -rn -A2 "Wallpaper" /usr/share/plasma/look-and-feel/org.choutes*/contents/defaults; cat /etc/xdg/kscreenlockerrc
grep -n "Choutes-Night" /usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/*.js
ls /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/ | grep -i choutes
log "SDDM theme loads (qml check)"
ls /usr/share/sddm/themes/choutes
useradd -m wafiq
RT=/tmp/rt; mkdir -p $RT; chown wafiq: $RT; chmod 700 $RT
Xvfb :5 -screen 0 1600x900x24 >/tmp/xvfb.log 2>&1 &
sleep 3
runuser -u wafiq -- env DISPLAY=:5 XDG_RUNTIME_DIR=$RT HOME=/home/wafiq QT_QPA_PLATFORM=xcb QT_QUICK_BACKEND=software \
  LIBGL_ALWAYS_SOFTWARE=1 XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true dbus-run-session -- bash -c '
    kwin_x11 >/tmp/kwin.log 2>&1 &
    sleep 4
    timeout 60 plasmashell --no-respawn >/tmp/plasma.log 2>&1 &
    sleep 40
    xwd -root -silent | convert xwd:- /tmp/shots/desktop-newuser.png
    pkill plasmashell; sleep 1
    timeout 25 sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/choutes >/tmp/sddm.log 2>&1 &
    sleep 15
    xwd -root -silent | convert xwd:- /tmp/shots/sddm.png
    pkill -f sddm-greeter; pkill kwin_x11; true'
log "wallpaper settings of a new user"
grep -B1 -A3 'wallpaperplugin\|\[Wallpaper\]' /home/wafiq/.config/plasma-org.kde.plasma.desktop-appletsrc 2>/dev/null | head -30
tail -15 /tmp/plasma.log; tail -15 /tmp/sddm.log
ls -l $OUT
