#!/usr/bin/env bash
# What Settings needs to show KDE modules inside its own window: headers of kcmutils and which
# modules are QML and which are QtWidgets.
set -uo pipefail
pacman -Syu --noconfirm --needed plasma-meta kinfocenter kcmutils kirigami cmake extra-cmake-modules gcc >/dev/null 2>&1
for h in kquickconfigmodule.h kquickconfigmoduleloader.h kcmoduleloader.h kabstractconfigmodule.h kcmodule.h kpluginmodel.h; do
  f=$(find /usr/include/KF6 -name "$h" | head -1); echo "===== $f"; sed -n '1,400p' "$f" | grep -v '^\s*\*\|^\s*/\*\*\|^\s*//' ; done
echo "===== kcmutils cmake"; ls /usr/lib/cmake | grep -i -E "kcm|kirigami|KF6Core|KF6Config"
for d in /usr/lib/qt6/plugins/plasma/kcms/*/; do echo "===== $d"; ls "$d"; done
echo "===== Qt version"; pacman -Q qt6-base qt6-declarative python-pyqt6 kcmutils
echo "===== kcmshell6 source hints"; strings /usr/bin/kcmshell6 | grep -i -E "kcm|module" | head -30
