#!/usr/bin/env bash
# Trial build of ChoutesOS Files (a GPL-2.0-or-later fork of Dolphin; its source is downloaded below)
# in a container: builds its archive library and Files at the release of 25 Dec 2026
# against the KDE libraries in the repositories, then opens it in ChoutesOS Dark and Light
# with the ChoutesOS icons and takes pictures. Nothing here is installed on a user's PC.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
FILES_SRC=https://raw.githubusercontent.com/ChoutesOS/pkgbuilds/4c1ff0d774888b460d47e939dd786982a16a17a6/choutes-files-src-20261225.tar.bin
FILES_SHA=2e430511f937fad6dc12c6b7787ac724b76155bc94d92b495f97166542a7dd0d   # Files and its archive library, 25 Dec 2026
mkdir -p "${OUT}"
pacman -Syu --noconfirm --needed base-devel git cmake ninja extra-cmake-modules python \
  qt6-base qt6-declarative qt6-multimedia qt6-wayland qt6-tools \
  kbookmarks kcodecs kcolorscheme kcompletion kconfig kcoreaddons kcrash kdbusaddons kfilemetadata \
  kguiaddons ki18n kiconthemes kcmutils kio knewstuff knotifications kparts purpose solid ktexteditor \
  ktextwidgets kuserfeedback kwallet kwidgetsaddons kwindowsystem kdoctools kirigami baloo baloo-widgets \
  packagekit-qt6 phonon-qt6 plasma-activities plasma-activities-stats plasma-wayland-protocols dolphin \
  brotli lz4 xz zstd bzip2 zlib openssl \
  plasma-integration breeze kwin mesa papirus-icon-theme xorg-server-xvfb picom feh xorg-xprop xdotool imagemagick dbus noto-fonts \
  xdg-user-dirs curl xdg-desktop-portal xdg-desktop-portal-kde kdialog zenity >/dev/null
pacman -Q dolphin kio qt6-base | tee "${OUT}/versions.txt"

mkdir -p /tmp/w && cd /tmp/w
curl -fsSL --retry 3 "${FILES_SRC}" -o /tmp/files-src.tar.xz
echo "${FILES_SHA}  /tmp/files-src.tar.xz" | sha256sum -c - | tee -a "${OUT}/versions.txt"
tar -xJf /tmp/files-src.tar.xz

# ChoutesOS changes (packages/choutes-files/*.patch).
for p in "${SRC}"/packages/choutes-files/*.patch; do echo "patch $(basename "$p")"; patch -d files -p1 --forward < "$p"; done

t0=$(date +%s)
cmake -S archive -B archive/build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Release >/tmp/archive.log 2>&1 \
  && ninja -C archive/build install >>/tmp/archive.log 2>&1 || { tail -60 /tmp/archive.log | tee "${OUT}/archive-fail.txt"; exit 1; }
cmake -S files -B files/build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Release >/tmp/files.log 2>&1 \
  || { tail -80 /tmp/files.log | tee "${OUT}/files-cmake-fail.txt"; exit 1; }
ninja -C files/build -k 0 >>/tmp/files.log 2>&1 || { { grep -B2 -A8 "error:\|FAILED" /tmp/files.log || tail -80 /tmp/files.log; } | head -200 | tee "${OUT}/files-build-fail.txt"; exit 1; }
ninja -C files/build install >>/tmp/files.log 2>&1 || { tail -60 /tmp/files.log | tee "${OUT}/files-install-fail.txt"; exit 1; }
install -Dm644 -t /usr/share/icons/hicolor/scalable/devices "${SRC}"/packages/choutes-files/choutes-files-*.svg
echo "build seconds: $(( $(date +%s) - t0 ))" | tee -a "${OUT}/versions.txt"

# libdolphinvcs on its own from the KDE release (as the package builds it): same exported
# symbols as the one in the repositories' Dolphin?
dv=$(pacman -Q dolphin | awk '{print $2}' | cut -d- -f1)
curl -fsSL --retry 3 "https://download.kde.org/stable/release-service/${dv}/src/dolphin-${dv}.tar.xz" -o "/tmp/dolphin-${dv}.tar.xz"
echo "dolphin-${dv}.tar.xz sha256 $(sha256sum "/tmp/dolphin-${dv}.tar.xz" | cut -d' ' -f1)" | tee -a "${OUT}/versions.txt"
tar -xf "/tmp/dolphin-${dv}.tar.xz" -C /tmp/w
mkdir -p /tmp/w/vcs && cp "${SRC}/packages/choutes-files/dolphinvcs.cmake" /tmp/w/vcs/CMakeLists.txt
cp /tmp/w/dolphin-${dv}/src/views/versioncontrol/kversioncontrolplugin.{h,cpp} /tmp/w/dolphin-${dv}/DolphinVcsConfig.cmake.in /tmp/w/vcs/
if cmake -S /tmp/w/vcs -B /tmp/w/vcs/build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DDOLPHIN_VERSION="${dv}" >/tmp/vcs.log 2>&1 \
   && ninja -C /tmp/w/vcs/build >>/tmp/vcs.log 2>&1 && DESTDIR=/tmp/vcsroot ninja -C /tmp/w/vcs/build install >>/tmp/vcs.log 2>&1; then
  find /tmp/vcsroot -type f -o -type l | sed 's|/tmp/vcsroot||' | sort > /tmp/vcs-ours.txt
  pacman -Ql dolphin | awk '{print $2}' | grep -E 'dolphinvcs|DolphinVcs|/include/' | grep -v '/$' | sort > /tmp/vcs-repo.txt
  echo "vcs files: ours vs the repositories' dolphin"; diff /tmp/vcs-repo.txt /tmp/vcs-ours.txt && echo "same files"
  nm -D --defined-only /usr/lib/libdolphinvcs.so.6 | awk '{print $3}' | sort > /tmp/sym-repo.txt
  nm -D --defined-only /tmp/vcsroot/usr/lib/libdolphinvcs.so.6 | awk '{print $3}' | sort > /tmp/sym-ours.txt
  diff /tmp/sym-repo.txt /tmp/sym-ours.txt && echo "libdolphinvcs: same $(wc -l < /tmp/sym-ours.txt) symbols"
else
  tail -40 /tmp/vcs.log; echo "libdolphinvcs build FAILED"
fi 2>&1 | tee "${OUT}/vcs-check.txt"

# ChoutesOS colours, icons and logo, from the packages users have.
REL=https://github.com/ChoutesOS/packages/releases/download/repo-x86_64
curl -fsSL --retry 3 -L "${REL}/choutes.db" -o /tmp/choutes.db
mkdir -p /tmp/db && bsdtar -xf /tmp/choutes.db -C /tmp/db
for p in choutes-plasma-theme choutes-branding; do
  f=$(grep -A1 -x '%FILENAME%' /tmp/db/${p}-[0-9]*/desc | tail -1)
  echo "using ${f}" | tee -a "${OUT}/versions.txt"
  curl -fsSL --retry 3 -L "${REL}/${f}" -o "/tmp/${f}"
  bsdtar -xf "/tmp/${f}" -C / usr/share/icons usr/share/color-schemes 2>/dev/null || bsdtar -xf "/tmp/${f}" -C / usr/share/icons
done
# The ChoutesOS window decoration (choutes-decoration), with the settings of this repository.
f=$(grep -A1 -x '%FILENAME%' /tmp/db/choutes-decoration-[0-9]*/desc | tail -1)
echo "using ${f}" | tee -a "${OUT}/versions.txt"
curl -fsSL --retry 3 -L "${REL}/${f}" -o "/tmp/${f}"
bsdtar -xf "/tmp/${f}" -C / usr etc
install -Dm644 "${SRC}/packages/choutes-decoration/klassyrc" /etc/xdg/klassy/klassyrc
ls /usr/share/icons | tee "${OUT}/icon-themes.txt"
ls /usr/share/color-schemes | tee "${OUT}/color-schemes.txt"
gtk-update-icon-cache -q /usr/share/icons/hicolor 2>/dev/null || true

# Breeze hides its title bar over Files, which draws its own row with the tabs and the window
# buttons (the exception the ChoutesOS breezerc is to carry).
cat > /etc/xdg/breezerc <<'RC'
[Common]
OutlineIntensity=OutlineLow
ShadowSize=ShadowLarge
ShadowStrength=160

[Windows]
DrawBorderOnMaximizedWindows=false
DrawTitleBarSeparator=false

[Windeco Exception 0]
Enabled=true
ExceptionPattern=org\\.kde\\.dolphin
ExceptionType=0
HideTitleBar=true
Mask=0
RC

useradd -m -s /bin/bash wafiq
U=/home/wafiq
runuser -u wafiq -- bash -c 'xdg-user-dirs-update; cd ~/Documents && for f in "Report 2026.odt" "Budget.ods" "Notes.txt" "Slides.odp"; do echo hello > "$f"; done
  mkdir -p ~/Documents/Projects ~/Documents/Invoices; cd ~/Downloads && head -c 2M /dev/urandom > "Grand Theft Auto IV.zip"; echo x > setup.sh
  for d in Wallpapers Fonts Themes Drivers; do mkdir -p "$d"; touch -d "6 days ago" "$d"; done; touch -d "20 days ago" setup.sh'
Xvfb :9 -screen 0 1280x800x24 >/dev/null 2>&1 &
sleep 2
# A desktop-like background, so the window edges and shadow show.
# feh also sets _XROOTPMAP_ID, which picom draws (and blurs) behind the glass.
magick -size 1280x800 gradient:'#3a2f5c'-'#15131f' /tmp/bg.png && DISPLAY=:9 feh --no-fehbg --bg-fill /tmp/bg.png || echo "no wallpaper" 
mkdir -p /tmp/rt /tmp/shots && chown wafiq: /tmp/rt /tmp/shots && chmod 700 /tmp/rt

shot() { # NAME SCHEME ICONS FOLDER [ACTION] [klassy]
  timeout -k 10 120 runuser -u wafiq -- env HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt NAME="$1" SCHEME="$2" ICONS="$3" FOLDER="$4" ACTION="${5:-}" WM="${6:-}" \
    dbus-run-session -- bash -c '
    rm -rf ~/.config/dolphinrc ~/.config/choutes* ~/.config/kwinrc ~/.local/share/dolphin ~/.local/state/dolphinstaterc
    cp "/usr/share/color-schemes/${SCHEME}.colors" ~/.config/kdeglobals
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "${ICONS}"
    export QT_QPA_PLATFORMTHEME=kde QT_QPA_PLATFORM=xcb QT_FORCE_STDERR_LOGGING=1
    # The wallpaper as a borderless window under Files (feh sets no root picture on this Xvfb).
    feh -x -g 1280x800+0+0 --zoom fill /tmp/bg.png > "/tmp/shots/${NAME}-info.txt" 2>&1 & sleep 1
    # rust-glass needs a compositor: picom blurs behind translucent windows as KWin does.
    if [ "${WM}" = klassy ]; then
      # The ChoutesOS decoration as ChoutesOS sets it for every account (KWin itself cannot run in
      # this container): Files reads its exceptions and draws its own window buttons.
      for kv in library=org.kde.klassy theme=Klassy BorderSize=None BorderSizeAuto=false ButtonsOnLeft=M ButtonsOnRight=IAX; do
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key "${kv%%=*}" "${kv#*=}"
      done
    fi
    # Always, as KWin on ChoutesOS: rounded popups with their shadows, the glass.
    picom --backend xrender --blur-method box --blur-size 15 --blur-background --no-fading-openclose > "/tmp/shots/${NAME}-picom.log" 2>&1 & sleep 3
    { pgrep -a picom || echo "picom not running"; tail -5 "/tmp/shots/${NAME}-picom.log"; } >> "/tmp/shots/${NAME}-info.txt"
    if [ -n "${FOLDER}" ]; then dolphin "${FOLDER}" > "/tmp/shots/${NAME}.log" 2>&1 & else dolphin > "/tmp/shots/${NAME}.log" 2>&1 & fi
    for i in $(seq 1 60); do w=$(xdotool search --onlyvisible --class dolphin 2>/dev/null | tail -n1); [ -n "$w" ] && break; sleep 0.5; done
    [ -n "$w" ] || { echo "no window"; tail -30 "/tmp/shots/${NAME}.log"; exit 1; }
    sleep 3; xdotool windowmove "$w" 60 60 windowsize "$w" 1000 640; sleep 2; xdotool windowmove "$w" 60 60 windowsize "$w" 1000 640; sleep 4
    xdotool getwindowgeometry "$w"; xprop -id "$w" WM_CLASS >> "/tmp/shots/${NAME}-info.txt" 2>&1 || true; grep -i "glass" "/tmp/shots/${NAME}.log" >> "/tmp/shots/${NAME}-info.txt" || true
    # ACTION: xdotool commands that open the part to show (a menu, a page, a dialog).
    # Steps split by " ; " run one after another (xdotool type would eat the rest).
    if [ -n "${ACTION}" ]; then
      echo "${ACTION}" | sed "s/ ; /\n/g" | while read -r step; do eval "xdotool ${step}" >> "/tmp/shots/${NAME}-info.txt" 2>&1; sleep 0.5; done
      sleep 3
    fi
    echo "dolphin windows: $(xdotool search --onlyvisible --class dolphin 2>/dev/null | wc -l)" >> "/tmp/shots/${NAME}-info.txt"
    import -window root "/tmp/shots/${NAME}.png"
    echo "picture ${NAME}"
    pkill -x dolphin; sleep 2; pkill -9 -x dolphin || true
  ' >> "${OUT}/run.log" 2>&1
  local rc=$?
  # portal daemons started by dbus-run-session outlive Dolphin; a pipe to tee would wait on them forever
  pkill -9 -u wafiq || true
  echo "--- ${1}:"; cat "/tmp/shots/${1}-info.txt" 2>/dev/null
  return ${rc}
}
# An Open or Save dialog of another app, as ChoutesOS sets it up (60-choutes-file-dialogs.conf,
# portals.conf): Qt and GTK apps ask the portal, which hands the dialog to choutes-files-portal.
shot_dialog() { # NAME SCHEME ICONS COMMAND
  # The session bus starts the portals with its own environment, so the desktop is set here.
  timeout -k 10 120 runuser -u wafiq -- env HOME="${U}" DISPLAY=:9 XDG_RUNTIME_DIR=/tmp/rt NAME="$1" SCHEME="$2" ICONS="$3" CMD="$4" \
    QT_QPA_PLATFORMTHEME=kde XDG_CURRENT_DESKTOP=KDE \
    dbus-run-session -- bash -c '
    cp "/usr/share/color-schemes/${SCHEME}.colors" ~/.config/kdeglobals
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "${ICONS}"
    export QT_QPA_PLATFORMTHEME=kde QT_QPA_PLATFORM=xcb XDG_CURRENT_DESKTOP=KDE QT_FORCE_STDERR_LOGGING=1
    export $(grep -v "^#" /usr/lib/environment.d/60-choutes-file-dialogs.conf | xargs)
    feh -x -g 1280x800+0+0 --zoom fill /tmp/bg.png > "/tmp/shots/${NAME}-info.txt" 2>&1 & sleep 1
    picom --backend xrender --blur-method box --blur-size 15 --blur-background --no-fading-openclose > /dev/null 2>&1 & sleep 2
    ${CMD} > "/tmp/shots/${NAME}.log" 2>&1 &
    sleep 15
    { echo "portal backends:"; pgrep -a -f "xdg-desktop-portal|choutes-files-portal"; } >> "/tmp/shots/${NAME}-info.txt"
    import -window root "/tmp/shots/${NAME}.png"
    echo "picture ${NAME}"
  ' >> "${OUT}/run.log" 2>&1
  local rc=$?
  pkill -9 -u wafiq || true
  echo "--- ${1}:"; cat "/tmp/shots/${1}-info.txt" 2>/dev/null
  grep -q choutes-files-portal "/tmp/shots/${1}-info.txt" || { echo "the portal did not use Files for ${1}"; rc=1; }
  return ${rc}
}
status=0
# With the ChoutesOS decoration, as on a user's PC: Files puts its window buttons in the row
# with the tabs (the decoration hides its own title bar over Files).
shot ChoutesDark-decoration ChoutesDark Choutes "" "" klassy || status=1
shot ChoutesLight-decoration ChoutesLight Choutes-Light "/home/wafiq/Documents" "" klassy || status=1
# Without a window manager, Files draws its own window buttons when told to (as under Breeze).
kwriteconfig6 --file /etc/xdg/dolphinrc --group Choutes --key OwnTitleBar true
# Folder colours for three pinned folders (chosen in the pane's menu on a user's PC).
for kv in Desktop=blue Documents=red Downloads=yellow Pictures=green; do
  kwriteconfig6 --file /etc/xdg/dolphinrc --group PinColors --key "file:///home/wafiq/${kv%%=*}" "${kv#*=}"
done
for scheme in ChoutesDark ChoutesLight; do
  [[ ${scheme} == ChoutesDark ]] && icons=Choutes || icons=Choutes-Light
  shot "${scheme}-home" "${scheme}" "${icons}" "" || status=1
  # The pane: section headings, coloured pins, disk use under each drive.
  # ChoutesOS window buttons: the close button under the pointer, then maximised (restore glyph)
  shot "${scheme}-buttons" "${scheme}" "${icons}" "" "mousemove 1037 78" || status=1
  shot "${scheme}-maximized" "${scheme}" "${icons}" "" "mousemove 991 78 click 1 ; sleep 2 ; mousemove 700 600" || status=1
  shot "${scheme}-sidebar" "${scheme}" "${icons}" "" "mousemove 134 487 click 1 ; sleep 1 ; mousemove 700 600" || status=1
  # Right-click a pin, open Folder colour.
  shot "${scheme}-pincolour" "${scheme}" "${icons}" "" "mousemove 134 307 click 3 ; sleep 1 ; key Down Down Down Down ; key Right" || status=1
  # Two panes: the command bar button left of Details.
  shot "${scheme}-twopanes" "${scheme}" "${icons}" "/home/wafiq/Documents" "mousemove 900 172 click 1 ; sleep 2 ; mousemove 700 600" || status=1
  # + opens a second tab; the cross of the first one (shown on hover) closes it again.
  shot "${scheme}-twotabs" "${scheme}" "${icons}" "" "mousemove 209 82 click 1 ; sleep 1 ; mousemove 700 600" || status=1
  shot "${scheme}-closetab" "${scheme}" "${icons}" "" "mousemove 209 82 click 1 ; sleep 1 ; mousemove 128 83 ; sleep 1 ; mousemove 167 83 click 1 ; sleep 1 ; mousemove 700 600" || status=1
  # Closing the only tab closes Files; the picture must show no Files window
  shot "${scheme}-closeonly" "${scheme}" "${icons}" "" "mousemove 128 83 ; sleep 1 ; mousemove 167 83 click 1 ; sleep 2" || status=1
  grep -q "dolphin windows: 0" "/tmp/shots/${scheme}-closeonly-info.txt" || { echo "closing the only tab left Files open"; status=1; }
  shot "${scheme}-documents" "${scheme}" "${icons}" "/home/wafiq/Documents" || status=1
  shot "${scheme}-downloads" "${scheme}" "${icons}" "/home/wafiq/Downloads" || status=1
  D=/home/wafiq/Downloads
  ROW="mousemove 500 332 click 1 sleep 0.5"   # selects Wallpapers
  shot "${scheme}-menu" "${scheme}" "${icons}" "$D" "${ROW} click 3" || status=1
  shot "${scheme}-moreoptions" "${scheme}" "${icons}" "$D" "${ROW} key shift+F10" || status=1
  shot "${scheme}-sort" "${scheme}" "${icons}" "$D" "mousemove 483 172 click 1" || status=1
  shot "${scheme}-view" "${scheme}" "${icons}" "$D" "mousemove 580 172 click 1" || status=1
  shot "${scheme}-new" "${scheme}" "${icons}" "$D" "mousemove 117 172 click 1" || status=1
  shot "${scheme}-more" "${scheme}" "${icons}" "$D" "mousemove 648 172 click 1" || status=1
  shot "${scheme}-details" "${scheme}" "${icons}" "$D" "${ROW} mousemove 1006 172 click 1" || status=1
  shot "${scheme}-share" "${scheme}" "${icons}" "$D" "${ROW} mousemove 361 172 click 1" || status=1
  shot "${scheme}-icons" "${scheme}" "${icons}" "$D" "mousemove 700 600 click 1 sleep 0.5 key ctrl+shift+2" || status=1
  shot "${scheme}-search" "${scheme}" "${icons}" "$D" "mousemove 930 124 click 1 ; type --delay 80 the ; key Return" || status=1
  shot "${scheme}-thispc" "${scheme}" "${icons}" "" "mousemove 134 487 click 1" || status=1
  shot "${scheme}-gallery" "${scheme}" "${icons}" "" "mousemove 133 245 click 1" || status=1
  shot "${scheme}-network" "${scheme}" "${icons}" "" "mousemove 138 551 click 1" || status=1
  shot "${scheme}-properties" "${scheme}" "${icons}" "$D" "${ROW} key alt+Return" || status=1
  shot "${scheme}-options" "${scheme}" "${icons}" "$D" "mousemove 700 600 click 1 sleep 0.5 key ctrl+shift+comma" || status=1
  shot "${scheme}-rename" "${scheme}" "${icons}" "$D" "${ROW} key F2" || status=1
  shot "${scheme}-delete" "${scheme}" "${icons}" "$D" "${ROW} key shift+Delete" || status=1
  shot "${scheme}-trash" "${scheme}" "${icons}" "$D" "${ROW} key Delete" || status=1
  shot "${scheme}-newfolder" "${scheme}" "${icons}" "$D" "mousemove 700 600 click 1 sleep 0.5 key ctrl+shift+n" || status=1
  shot "${scheme}-moreoptions-bg" "${scheme}" "${icons}" "$D" "mousemove 700 600 click 1 sleep 0.5 key shift+F10" || status=1
  shot "${scheme}-bin" "${scheme}" "${icons}" "trash:/" "mousemove 700 600 click 3" || status=1
  shot "${scheme}-binmore" "${scheme}" "${icons}" "trash:/" "mousemove 700 600 click 1 sleep 0.5 key shift+F10" || status=1
  shot "${scheme}-binprops" "${scheme}" "${icons}" "trash:/" "mousemove 700 600 click 3 sleep 1 key Up sleep 0.5 key Return" || status=1
  shot_dialog "${scheme}-open-qt" "${scheme}" "${icons}" "kdialog --getopenfilename /home/wafiq/Documents" || status=1
  shot_dialog "${scheme}-save-qt" "${scheme}" "${icons}" "kdialog --getsavefilename /home/wafiq/Documents/Untitled.txt" || status=1
  shot_dialog "${scheme}-open-gtk" "${scheme}" "${icons}" "zenity --file-selection" || status=1
done
grep -ih "qml\|warning\|error" /tmp/shots/*.log | sort -u | head -60 | tee "${OUT}/warnings.txt" || true

for f in /tmp/shots/*.png; do
  [ -f "${f}" ] || { status=1; continue; }
  name=$(basename "${f}" .png)
  magick "${f}" -quality 88 "/tmp/${name}.jpg"; cp "/tmp/${name}.jpg" "${OUT}/"
  echo "=== BEGIN ${name}.jpg"; base64 -w 0 "/tmp/${name}.jpg"; echo; echo "=== END"
done
exit ${status}
