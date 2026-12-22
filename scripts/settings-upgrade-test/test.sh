#!/usr/bin/env bash
# Upgrade test of choutes-settings in an Arch Linux container: installs 0.19.0-30, -31 or -32
# (built from git), then installs the new version with /usr/lib/choutes/offline-update (the script
# that Software runs at the restart), with the PATH and environment of a systemd service.
# Usage: test.sh SOURCE_DIR OUT_DIR [NEW_PKG_URL]
set -uo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
cat >> /etc/pacman.conf <<'CONF'
[multilib]
Include = /etc/pacman.d/mirrorlist
CONF
pacman -Syu --noconfirm --needed base-devel git python flatpak zram-generator plasma-workspace dolphin grub \
  wine wine-mono wine-gecko winetricks lib32-libpulse lib32-alsa-lib lib32-alsa-plugins lib32-pipewire lib32-gnutls \
  lib32-libxcomposite lib32-libxinerama lib32-libjpeg-turbo lib32-ocl-icd cups >/tmp/deps.log 2>&1 || { tail -30 /tmp/deps.log; exit 1; }
git config --system --add safe.directory '*'
grep -n keyboxd /etc/pacman.d/gnupg/common.conf 2>/dev/null | tee "${OUT}/keyboxd.txt"

useradd -m builder
build() {   # build COMMIT PACKAGE -> path of the built package
  local d="/tmp/b-$1-$2"
  rm -rf "${d}"; mkdir -p "${d}"
  git -C "${SRC}" archive "$1" "packages/$2" | tar -x -C "${d}"
  chown -R builder: "${d}"
  runuser -u builder -- bash -c "cd '${d}/packages/$2' && makepkg --nodeps --force --noconfirm" >"${d}.log" 2>&1 || { tail -30 "${d}.log" >&2; return 1; }
  ls "${d}/packages/$2"/*.pkg.tar.zst
}
NEW_REF="${NEW_REF:-HEAD}"
printing=$(build "${NEW_REF}" choutes-printing) || exit 1
p30=$(build 39484a9 choutes-settings) || exit 1
p31=$(build 2ad0b59 choutes-settings) || exit 1
p32=$(build 3b051f3 choutes-settings) || exit 1
pnew=$(build "${NEW_REF}" choutes-settings) || exit 1
curl -fsSL -o /tmp/choutes-settings-0.19.0-33-any.pkg.tar.zst \
  https://github.com/ChoutesOS/packages/releases/download/repo-x86_64/choutes-settings-0.19.0-33-any.pkg.tar.zst || exit 1
p33=/tmp/choutes-settings-0.19.0-33-any.pkg.tar.zst
pacman -Qo /etc/xdg/plasmanotifyrc | tee "${OUT}/owner.txt"
cp /etc/xdg/plasmanotifyrc "${OUT}/plasmanotifyrc.orig"
mkdir -p /repo
if [[ "${NEW_SOURCE:-published}" == published ]]; then
  curl -fsSL -o /repo/choutes-settings-0.19.0-33-any.pkg.tar.zst \
    https://github.com/ChoutesOS/packages/releases/download/repo-x86_64/choutes-settings-0.19.0-33-any.pkg.tar.zst || exit 1
else
  cp "${pnew}" /repo/
fi
cp "${printing}" /repo/
repo-add -q /repo/choutes.db.tar.zst /repo/*.pkg.tar.zst
ls /repo | tee "${OUT}/repo.txt"
# The ChoutesOS helpers that the offline update uses (from choutes-apps of this checkout).
install -Dm644 "${SRC}/packages/choutes-apps/choutes-pacman-token.sh" /usr/lib/choutes/pacman-token.sh
install -Dm755 "${SRC}/packages/choutes-apps/choutes-offline-update" /usr/lib/choutes/offline-update
# The keyring in the classic format, as Software leaves it before the restart.
sed -i '/use-keyboxd/d' /etc/pacman.d/gnupg/common.conf 2>/dev/null
rm -rf /etc/pacman.d/gnupg; pacman-key --init >/dev/null 2>&1; pacman-key --populate archlinux >/dev/null 2>&1
ls /etc/pacman.d/gnupg | tee -a "${OUT}/keyboxd.txt"
cat >> /etc/pacman.conf <<'CONF'
[choutes]
SigLevel = Optional TrustAll
Server = file:///repo
CONF
pacman -Sy >/dev/null
U=/home/wafiq; useradd -m wafiq

tokened() {   # a command with the one-time key of Software
  bash -c '. /usr/lib/choutes/pacman-token.sh; choutes_pacman_token; "$@"' _ "$@"
}

rc_all=0
for from in ${FROM_LIST:-30 31 32}; do
  eval "old=\${p${from}}"
  echo "===== from 0.19.0-${from}" | tee -a "${OUT}/summary.txt"
  cp "${OUT}/plasmanotifyrc.orig" /etc/xdg/plasmanotifyrc
  ow=(); [[ "${from}" == 33 ]] && ow=(--overwrite /etc/xdg/plasmanotifyrc)   # -33 installs only by force
  tokened pacman -U --noconfirm "${ow[@]}" "${printing}" "${old}" >"${OUT}/install-${from}.log" 2>&1 || { echo "install of -${from} failed" | tee -a "${OUT}/summary.txt"; tail -20 "${OUT}/install-${from}.log"; rc_all=1; continue; }
  pacman -Q choutes-settings | tee -a "${OUT}/summary.txt"
  # What Software leaves for the restart: offline-prepare system (gate held: only ChoutesOS packages).
  rm -rf /var/lib/choutes/offline-update; install -d -m 755 /var/lib/choutes/offline-update
  echo "${SYNC_LINE:-choutes-settings}" > /var/lib/choutes/offline-update/sync
  ln -sfn /var/lib/choutes/offline-update /system-update
  rm -f /var/log/choutes-offline-update.log /run/choutes-offline-update.lines
  env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/bin LANG=C.UTF-8 HOME=/root \
    setsid bash -c 'timeout 900 /usr/lib/choutes/offline-update </dev/null' >"${OUT}/offline-${from}.out" 2>&1
  cp /var/log/choutes-offline-update.log "${OUT}/offline-${from}.log" 2>/dev/null
  cp /var/lib/choutes/offline-update/result.json "${OUT}/result-${from}.json" 2>/dev/null
  cat "${OUT}/result-${from}.json" 2>/dev/null; echo
  after=$(pacman -Q choutes-settings)
  echo "after: ${after}" | tee -a "${OUT}/summary.txt"
  cp /etc/xdg/plasmanotifyrc "${OUT}/plasmanotifyrc-${from}" 2>/dev/null
  rcok=1
  grep -qxF '[Applications][org.kde.dolphin]' /etc/xdg/plasmanotifyrc 2>/dev/null && echo "dolphin group: yes" | tee -a "${OUT}/summary.txt" || { echo "dolphin group: NO" | tee -a "${OUT}/summary.txt"; rcok=0; }
  if grep -vxF -f /etc/xdg/plasmanotifyrc "${OUT}/plasmanotifyrc.orig" | grep -q .; then
    echo "plasma-workspace lines lost" | tee -a "${OUT}/summary.txt"; [[ "${from}" == 33 ]] || rcok=0
  else echo "plasma-workspace lines kept" | tee -a "${OUT}/summary.txt"; fi
  grep -q '"state": "ok"' "${OUT}/result-${from}.json" 2>/dev/null && [[ "${after}" == "choutes-settings ${EXPECT:-0.19.0-33}" && "${rcok}" == 1 ]] \
    && echo "PASS from -${from}" | tee -a "${OUT}/summary.txt" || { echo "FAIL from -${from}" | tee -a "${OUT}/summary.txt"; sed -n '1,200p' "${OUT}/offline-${from}.log"; rc_all=1; }
done
tail -n 30 /var/log/choutes-warnings.log 2>/dev/null | tee "${OUT}/warnings.txt"
exit "${rc_all}"
