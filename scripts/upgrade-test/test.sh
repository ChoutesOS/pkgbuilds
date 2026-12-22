#!/usr/bin/env bash
# Upgrade test for choutes-music-widgets 1.0.0 and choutes-plasma-theme 0.19.5, the way Software
# installs an update: a ChoutesOS system with the packages of packages.choutes.com, the new
# packages in a repository that comes first, the download before the restart (pacman -Syuw), then
# /usr/lib/choutes/offline-update (system-update.target) with "sync = all". Checks the result of
# the offline update, the versions, the lock screen build, the new units, and the weather helper
# without a network.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
P=/usr/bin/pacman      # choutes-settings blocks pacman -Syu at /usr/local/bin/pacman by design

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
${P} -Syu --noconfirm --needed base-devel git cmake extra-cmake-modules gettext >/dev/null

# 1. The system as it is now: the published ChoutesOS packages.
# shortcut: choutes-settings 0.19.0-33 and plasma-workspace both own /etc/xdg/plasmanotifyrc (reported); overwrite only here to test the two new packages.
${P} -S --noconfirm --needed --overwrite /etc/xdg/plasmanotifyrc choutes-settings choutes-app-base choutes-store choutes-plasma-theme sddm plasma-desktop >/tmp/install-old.log 2>&1 \
  || { tail -40 /tmp/install-old.log; exit 1; }
${P} -Q choutes-plasma-theme choutes-settings choutes-app-base choutes-store | tee "${OUT}/before.txt"
useradd -m -s /bin/bash wafiq

# 2. Build the two new packages from this checkout.
useradd -m builder
for pkg in choutes-music-widgets choutes-plasma-theme; do
  cp -r "${SRC}/packages/${pkg}" "/tmp/build-${pkg}"
  chown -R builder: "/tmp/build-${pkg}"
  if [[ "${pkg}" == choutes-music-widgets ]]; then
    mapfile -t deps < <(bash -c "source /tmp/build-${pkg}/PKGBUILD; printf '%s\n' \"\${depends[@]}\" \"\${makedepends[@]}\"")
    ${P} -S --noconfirm --needed "${deps[@]}" >/dev/null
  fi
  runuser -u builder -- bash -c "cd /tmp/build-${pkg} && makepkg --nodeps --force --noconfirm --clean" >"/tmp/build-${pkg}.log" 2>&1 \
    || { tail -60 "/tmp/build-${pkg}.log"; exit 1; }
done
# Undo what the build needed, so that the update has to bring the new dependencies itself.
${P} -Rns --noconfirm cava noto-fonts-cjk python-websockets qt6-websockets 2>/dev/null || true

# 3. A repository with the new packages, before [choutes].
mkdir -p /srv/new
cp /tmp/build-choutes-*/*.pkg.tar.zst /srv/new/
repo-add -q /srv/new/choutes-new.db.tar.gz /srv/new/*.pkg.tar.zst
python3 - <<'PY'
p = "/etc/pacman.conf"
s = open(p).read()
s = s.replace("\n[choutes]\n", "\n[choutes-new]\nSigLevel = Never\nServer = file:///srv/new\n\n[choutes]\n", 1)
open(p, "w").write(s)
PY

# 4. What Software does before the restart: download everything, then arm the offline update.
${P} -Syuw --noconfirm >/tmp/download.log 2>&1 || { tail -40 /tmp/download.log; exit 1; }
D=/var/lib/choutes/offline-update
mkdir -p "${D}"
echo all > "${D}/sync"
echo system > "${D}/kind"
ln -sf "${D}" /system-update
# The keyring check of the offline update: Software repairs keyboxd keyrings before; do the same.
sed -i '/^[[:space:]]*use-keyboxd/d' /etc/pacman.d/gnupg/common.conf 2>/dev/null || true
if [[ ! -s /etc/pacman.d/gnupg/pubring.gpg ]]; then
  gpg --homedir /etc/pacman.d/gnupg --export > /tmp/keys.gpg 2>/dev/null
  gpg --homedir /etc/pacman.d/gnupg --export-ownertrust > /tmp/trust.txt 2>/dev/null
  rm -rf /tmp/g && mkdir -m 700 /tmp/g && cp /etc/pacman.d/gnupg/{gpg.conf,common.conf} /tmp/g/ 2>/dev/null || true
  gpg --homedir /tmp/g --batch --import /tmp/keys.gpg 2>/dev/null; gpg --homedir /tmp/g --import-ownertrust /tmp/trust.txt 2>/dev/null
  cp /tmp/g/pubring.gpg /etc/pacman.d/gnupg/ 2>/dev/null || cp /tmp/g/pubring.kbx /etc/pacman.d/gnupg/pubring.gpg
fi

# No systemd in the container: systemctl answers "not active" and the restart only writes a line.
mkdir -p /usr/local/sbin
cat > /usr/local/sbin/systemctl <<'SH'
#!/bin/bash
case "$1" in
  reboot) echo "SYSTEMCTL REBOOT" >> /tmp/reboot; exit 0 ;;
  is-active|-q) exit 3 ;;
  *) exit 0 ;;
esac
SH
chmod 755 /usr/local/sbin/systemctl

# 5. The offline update itself.
set +e
timeout 1800 /usr/lib/choutes/offline-update > "${OUT}/offline-update.out" 2>&1
rc=$?
set -e
cp /var/log/choutes-offline-update.log "${OUT}/" 2>/dev/null || true
cat "${D}/result.json" | tee "${OUT}/result.json"; echo
echo "offline-update exit ${rc}; reboot asked: $(cat /tmp/reboot 2>/dev/null)"
${P} -Q choutes-plasma-theme choutes-music-widgets cava | tee "${OUT}/after.txt"

fail=0
python3 -c "import json,sys; r=json.load(open('${D}/result.json')); sys.exit(0 if r['state']=='ok' else 1)" || { echo "FAIL: result is not ok"; fail=1; }
${P} -Q choutes-plasma-theme | grep -q ' 0.19.5-1$' || { echo "FAIL: theme not 0.19.5-1"; fail=1; }
${P} -Q choutes-music-widgets | grep -q ' 1.0.0-1$' || { echo "FAIL: music-widgets not 1.0.0-1"; fail=1; }
grep -nE -B8 '^error|warning: .*(failed|could not)|Traceback|could not be completed' "${OUT}/offline-update.out" && { echo "FAIL: errors in the update"; fail=1; }

# 6. The lock screen that the hooks built, the new units, the weather helper without a network.
L=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
ls -l "${L}" | tee "${OUT}/lockscreen.txt"
for f in ChoutesLock.qml ChoutesCaps.qml ChoutesLockSide.qml ChoutesLockMedia.qml; do
  [[ -s "${L}/${f}" ]] || { echo "FAIL: ${f} missing in the lock screen"; fail=1; }
done
grep -q choutesLockLoader "${L}/LockScreenUi.qml" || { echo "FAIL: loader not in LockScreenUi.qml"; fail=1; }
grep -l '@SDDM@\|@LOGO@\|@INFO@' "${L}"/Choutes*.qml && { echo "FAIL: placeholders left"; fail=1; }
/usr/lib/choutes/lockscreen-build --check 2>&1 | tail -3 || true
for u in /usr/lib/systemd/system/choutes-weather.service /usr/lib/systemd/system/choutes-weather.timer /usr/lib/systemd/user/choutes-lock-notify.service; do
  [[ -f "${u}" ]] || { echo "FAIL: ${u} missing"; fail=1; }
done
readlink /usr/lib/systemd/system/timers.target.wants/choutes-weather.timer
readlink /usr/lib/systemd/user/plasma-workspace.target.wants/choutes-lock-notify.service
SYSTEMD_LOG_LEVEL=err /usr/bin/systemd-analyze verify /usr/lib/systemd/system/choutes-weather.service \
  /usr/lib/systemd/system/choutes-weather.timer 2>&1 | grep -v 'Failed to\|not found' | head || true
python3 -m py_compile /usr/lib/choutes/weather /usr/lib/choutes/lock-notify 2>&1 && echo "python syntax ok"
set +e
CHOUTES_WEATHER_DIR=/tmp/w timeout 60 /usr/lib/choutes/weather; echo "weather without network: exit $?"
set -e
ls -la /tmp/w 2>/dev/null
ls /usr/share/plasma/plasmoids | grep -E 'audio.visualizer|spotifylyrics|musicplayer' | tee "${OUT}/plasmoids.txt"
[[ "$(wc -l < "${OUT}/plasmoids.txt")" == 3 ]] || { echo "FAIL: widgets missing"; fail=1; }
${P} -Qkk choutes-plasma-theme choutes-music-widgets 2>&1 | grep -v ' 0 altered files' | head
echo "RESULT fail=${fail}"
exit "${fail}"
