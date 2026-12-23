#!/bin/bash
# What KDE System Settings (systemsettings) provides and what depends on it, on a full Plasma install.
set -u
pacman -Syu --noconfirm --needed plasma-meta kinfocenter kcmutils pacman-contrib binutils >/dev/null 2>&1 || true
echo "== systemsettings version"; pacman -Q systemsettings
echo "== reverse deps (pactree -r -d1)"; pactree -r -d1 systemsettings
echo "== reverse deps incl. optional"; pacman -Qi systemsettings | sed -n '/Required By/,/Conflicts/p'
echo "== files"; pacman -Qlq systemsettings | grep -v '/locale/\|/doc/'
echo "== plasma-meta depends"; pacman -Qi plasma-meta | sed -n '/Depends On/,/Optional/p'
echo "== kinfocenter files (bin)"; pacman -Qlq kinfocenter | grep -E 'bin/|applications/'
ls -l /usr/bin/kinfocenter 2>/dev/null; file /usr/bin/kinfocenter
echo "== KCMs by package"; for f in /usr/lib/qt6/plugins/plasma/kcms/systemsettings/*.so /usr/lib/qt6/plugins/plasma/kcms/systemsettings_qwidgets/*.so; do echo "$(basename "$f" .so) $(pacman -Qoq "$f")"; done
echo "== kcmshell6 owner"; pacman -Qo /usr/bin/kcmshell6
echo "== libs mentioning systemsettings exec"; for f in /usr/lib/libKF6KCMUtils*.so* /usr/lib/libKF6KIO*.so.6 /usr/lib/libPlasma*.so.6; do [ -f "$f" ] && echo "$f: $(strings "$f" | grep -c '^systemsettings$')"; done
echo "== desktop files with systemsettings in Exec"; grep -l 'Exec=.*systemsettings' /usr/share/applications/*.desktop /etc/xdg/autostart/*.desktop 2>/dev/null
echo "== QML/plugins invoking systemsettings"; grep -rl --include=*.qml 'systemsettings' /usr/share/plasma /usr/lib/qt6/qml 2>/dev/null | head -40
grep -rlI 'systemsettings' /usr/lib/qt6/plugins 2>/dev/null | head -40
echo "== KCMLauncher strings"; strings /usr/lib/libKF6KCMUtils.so.6 | grep -i -E 'systemsettings|kcmshell' 
echo "== systemsettings optdepends"; pacman -Qi systemsettings | sed -n '/Optional Deps/,/Required By/p'
echo "== kcm desktop/json aliases"; ls /usr/share/applications | grep -E '^kcm_' | head -80
