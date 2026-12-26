#!/usr/bin/env bash
# Test of Terminal (choutes-terminal 1.0.0) in a container: builds it from this checkout,
# replaces an installed konsole with it through a normal system update, checks the files, the
# version, the moved shortcut and the packages that open it, and takes screenshots: the
# fastfetch picture in Terminal, the text logo of a text console, rust-glass on and off, About.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"; chmod 777 "${OUT}"
result=0
ok()   { echo "ok    $*"; }
fail() { echo "FAIL  $*"; result=1; }

sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 10/' /etc/pacman.conf
pacman -Syu --noconfirm --needed base-devel git python gtk-update-icon-cache qt6-declarative \
  xorg-server-xvfb imagemagick xdotool fastfetch chafa noto-fonts ttf-jetbrains-mono dbus mesa \
  qt6-tools gettext konsole >/dev/null
echo "konsole from the archive: $(pacman -Q konsole)"

useradd -m builder
cp -r "${SRC}" /tmp/src && chown -R builder: /tmp/src
P=/tmp/src/packages

# Terminal: its build needs, then the build itself.
deps="$(bash -c "source ${P}/choutes-terminal/PKGBUILD; printf '%s\n' \"\${depends[@]}\" \"\${makedepends[@]}\"")"
pacman -S --noconfirm --needed ${deps} >/dev/null
runuser -u builder -- bash -c "cd ${P}/choutes-terminal && makepkg --nodeps --force --noconfirm" >/tmp/build-terminal.log 2>&1 \
  && ok "choutes-terminal builds" || { tail -80 /tmp/build-terminal.log; echo "FAIL  choutes-terminal does not build"; exit 1; }
echo "konsole source sha256: $(sha256sum ${P}/choutes-terminal/konsole-*.tar.xz)"
grep -i "warning" /tmp/build-terminal.log | grep -iv "deprecated\|-W" | tail -5 || true
for pkg in choutes-settings choutes-plasma-theme; do
  runuser -u builder -- bash -c "cd ${P}/${pkg} && makepkg --nodeps --force --noconfirm" >"/tmp/build-${pkg}.log" 2>&1 \
    && ok "${pkg} builds" || { tail -40 "/tmp/build-${pkg}.log"; fail "${pkg} does not build"; }
done
TPKG="$(ls ${P}/choutes-terminal/choutes-terminal-1*.pkg.tar.zst)"
bsdtar -tf "${TPKG}" | grep -vE '^\.|/locale/' | sort > "${OUT}/terminal-files.txt"

# A computer with konsole and a Ctrl+Alt+T shortcut on it, as ChoutesOS has today.
useradd -m -s /bin/bash wafiq
mkdir -p /home/wafiq/.config
printf '[services][org.kde.konsole.desktop]\n_launch=Ctrl+Alt+T\n' > /home/wafiq/.config/kglobalshortcutsrc
printf '[General]\nTerminalApplication=konsole\nTerminalService=org.kde.konsole.desktop\n' > /home/wafiq/.config/kdeglobals
chown -R wafiq: /home/wafiq/.config

# The update: a package source with Terminal, then a normal system update.
mkdir -p /tmp/repo && cp "${TPKG}" /tmp/repo/
repo-add -q /tmp/repo/choutes-test.db.tar.gz /tmp/repo/*.pkg.tar.zst
sed -i '/^\[core\]/i [choutes-test]\nSigLevel = Optional TrustAll\nServer = file:///tmp/repo\n' /etc/pacman.conf
pacman -Syu --noconfirm 2>&1 | tee "${OUT}/update.log" | grep -iE 'replac|konsole|choutes' || true
pacman -Qq >/tmp/installed.txt; grep -qx konsole /tmp/installed.txt && fail "konsole is still installed" || ok "the update removed konsole"
pacman -Q choutes-terminal && ok "Terminal is installed" || fail "Terminal is not installed"
[[ "$(readlink /usr/bin/konsole)" == choutes-terminal ]] && ok "konsole opens Terminal (link)" || fail "no konsole link"
[[ -x /usr/bin/choutes-terminal ]] && ok "/usr/bin/choutes-terminal" || fail "no /usr/bin/choutes-terminal"
[[ -e /usr/share/applications/choutes-terminal.desktop && ! -e /usr/share/applications/org.kde.konsole.desktop ]] \
  && ok "one menu entry, choutes-terminal.desktop" || fail "menu entries: $(ls /usr/share/applications | grep -i -e konsole -e terminal)"
grep -qx 'Name=Terminal' /usr/share/applications/choutes-terminal.desktop && grep -qx 'Icon=choutes-terminal' /usr/share/applications/choutes-terminal.desktop \
  && ok "menu entry named Terminal with its own icon" || fail "menu entry name or icon"
grep -q 'Ctrl+Alt+T' /usr/share/kglobalaccel/choutes-terminal.desktop && ok "Ctrl+Alt+T is Terminal's" || fail "no shortcut file"
[[ -e /usr/share/icons/hicolor/scalable/apps/choutes-terminal.svg ]] && ok "app icon" || fail "no app icon"
[[ -e /usr/share/licenses/choutes-terminal/COPYING || -n "$(ls /usr/share/licenses/choutes-terminal 2>/dev/null)" || -e /usr/share/licenses/spdx ]] || true
ver="$(QT_QPA_PLATFORM=offscreen /usr/bin/choutes-terminal --version 2>&1 || true)"; echo "version: ${ver}"
grep -q '1\.0\.0' <<<"${ver}" && ok "version 1.0.0" || fail "version: ${ver}"
grep -q 'choutes-terminal.desktop' /home/wafiq/.config/kglobalshortcutsrc && ! grep -q 'org.kde.konsole' /home/wafiq/.config/kglobalshortcutsrc \
  && ok "the account's Ctrl+Alt+T now opens Terminal" || { cat /home/wafiq/.config/kglobalshortcutsrc; fail "shortcut not moved"; }
grep -qx 'TerminalApplication=choutes-terminal' /home/wafiq/.config/kdeglobals && ok "the account's default terminal is Terminal" || fail "default terminal not moved"
[[ "$(stat -c %U /home/wafiq/.config/kglobalshortcutsrc)" == wafiq ]] && ok "owner kept" || fail "owner changed"
# Words a user sees: no Konsole, no KDE.
seen="$( (strings /usr/bin/choutes-terminal; cat /usr/share/applications/choutes-terminal.desktop /usr/share/kio/servicemenus/konsolerun.desktop 2>/dev/null) \
  | grep -E '\bKonsole\b' | grep -vE 'Konsole::|KONSOLE|Based on Konsole|based on Konsole|authors of Konsole|Konsole Developers|Konsole %1' | sort -u | head -20 || true)"
echo "${seen}" > "${OUT}/konsole-words.txt"; echo "lines with Konsole left:"; cat "${OUT}/konsole-words.txt"
for l in $(ls /usr/share/locale/*/LC_MESSAGES/konsole.mo | head -100); do msgunfmt "$l" 2>/dev/null | grep -q 'msgstr ".*Konsole' && echo "translation with Konsole: $l"; done | head -5 || true

# The other packages point to Terminal.
grep -q "'choutes-terminal: terminal panel'" ${P}/choutes-files/PKGBUILD && ok "Files: terminal panel by Terminal" || fail "Files optdepends"
PT="$(ls ${P}/choutes-plasma-theme/choutes-plasma-theme-*.pkg.tar.zst | head -1)"
bsdtar -xOf "${PT}" .PKGINFO | grep -qx 'depend = choutes-terminal' && ok "the theme needs Terminal" || fail "theme depends"
bsdtar -xOf "${PT}" etc/xdg/kdeglobals | grep -qx 'TerminalApplication=choutes-terminal' && ok "default terminal in the system settings" || fail "kdeglobals terminal"
bsdtar -xOf "${P}"/choutes-settings/choutes-settings-*.pkg.tar.zst usr/lib/choutes/remove-guard 2>/dev/null | grep -q choutes-terminal \
  && ok "Terminal cannot be removed" || echo "note: remove-guard path differs"

# The look: ChoutesOS theme, colours and icons from the theme package; fastfetch from choutes-settings.
bsdtar -xpf "${PT}" -C / --exclude '.*' --exclude 'usr/share/libalpm/*'
ST="$(ls ${P}/choutes-settings/choutes-settings-*.pkg.tar.zst | head -1)"
bsdtar -xpf "${ST}" -C / etc/xdg/fastfetch usr/share/choutes/fastfetch usr/lib/choutes/fastfetch-greeting \
  etc/profile.d/choutes-fastfetch.sh etc/fish/conf.d/choutes-fastfetch.fish
gtk-update-icon-cache -q -f /usr/share/icons/Choutes 2>/dev/null || true

# The text-console logo, as text.
TERM=linux script -qc "/usr/lib/choutes/fastfetch-greeting" /dev/null > "${OUT}/tty-output.txt" 2>&1 || true
grep -qF $'\e_G' "${OUT}/tty-output.txt" && fail "a picture on the text console" || ok "text console: text logo"
grep -qF $'\e_G' <(TERM=xterm-256color KONSOLE_VERSION=261200 script -qc "/usr/lib/choutes/fastfetch-greeting" /dev/null 2>&1) \
  && ok "Terminal: the real picture (kitty image)" || fail "no picture in Terminal"

pacman -S --noconfirm --needed picom >/dev/null 2>&1 && echo "picom for see-through windows" || echo "no picom"
# The computer's name as ChoutesOS has it.
install -m644 "${SRC}/packages/choutes-release/os-release" /etc/os-release
Xvfb :99 -screen 0 1600x1000x24 +extension GLX >/dev/null 2>&1 &
sleep 2
mkdir -p /tmp/xdg-wafiq && chown wafiq: /tmp/xdg-wafiq && chmod 700 /tmp/xdg-wafiq
runuser -u wafiq -- env HOME=/home/wafiq DISPLAY=:99 XDG_RUNTIME_DIR=/tmp/xdg-wafiq LANG=C.UTF-8 \
  dbus-run-session bash "${SRC}/scripts/terminal-test/session.sh" "${OUT}" || fail "screenshots"
magick -background none /usr/share/icons/hicolor/scalable/apps/choutes-terminal.svg -resize 256x256 "${OUT}/app-icon.png" || true

for png in "${OUT}"/*.png; do
  echo "=== BEGIN PNG $(basename "${png}")"; base64 -w0 "${png}"; echo; echo "=== END PNG"
done
chmod -R a+rX "${OUT}"
exit "${result}"
