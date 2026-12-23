#!/usr/bin/env bash
# Upgrade test of choutes-apps (Software) in an Arch Linux container: installs 5.5.17 (built from
# git), then installs the new version with /usr/lib/choutes/offline-update (the script that
# Software runs at the restart), with the PATH and environment of a systemd service, once with
# only the ChoutesOS packages and once with every update. Then the package check of the installed
# windows (choutes-apps --selftest) runs as a user.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -uo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}"
OLD_REF="${OLD_REF:-8662cc0}"      # choutes-apps 5.5.17-1, the version on the computers now
NEW_REF="${NEW_REF:-HEAD}"
EXPECT="${EXPECT:-5.5.19-1}"
APPS="choutes-app-base choutes-store choutes-driver-manager choutes-cleaner choutes-welcome"
cat >> /etc/pacman.conf <<'CONF'
[multilib]
Include = /etc/pacman.d/mirrorlist
CONF
pacman -Syu --noconfirm --needed base-devel git python libarchive plymouth btrfs-progs snapper \
  xorg-server-xvfb ttf-dejavu >/tmp/deps.log 2>&1 || { tail -30 /tmp/deps.log; exit 1; }
git config --system --add safe.directory '*'

useradd -m builder
build() {   # build COMMIT PACKAGE -> paths of the built packages
  local d="/tmp/b-$1-$2"
  rm -rf "${d}"; mkdir -p "${d}"
  git -C "${SRC}" archive "$1" "packages/$2" | tar -x -C "${d}"
  chown -R builder: "${d}"
  runuser -u builder -- bash -c "cd '${d}/packages/$2' && makepkg --nodeps --force --noconfirm" >"${d}.log" 2>&1 || { tail -30 "${d}.log" >&2; return 1; }
  ls "${d}/packages/$2"/*.pkg.tar.zst
}
branding=$(build "${NEW_REF}" choutes-branding) || exit 1
shim=$(build "${NEW_REF}" shim-signed) || exit 1
old=$(build "${OLD_REF}" choutes-apps) || exit 1
new=$(build "${NEW_REF}" choutes-apps) || exit 1
echo "${new}" | tee "${OUT}/built.txt"
mkdir -p /repo
cp ${new} ${branding} ${shim} /repo/
repo-add -q /repo/choutes.db.tar.zst /repo/*.pkg.tar.zst
ls /repo | tee "${OUT}/repo.txt"
cat >> /etc/pacman.conf <<'CONF'
[choutes]
SigLevel = Optional TrustAll
Server = file:///repo
CONF
pacman -Sy >/dev/null
useradd -m wafiq

# The keyring in the classic format, as Software leaves it before the restart.
sed -i '/use-keyboxd/d' /etc/pacman.d/gnupg/common.conf 2>/dev/null
rm -rf /etc/pacman.d/gnupg; pacman-key --init >/dev/null 2>&1; pacman-key --populate archlinux >/dev/null 2>&1

rc_all=0
for mode in choutes all; do
  echo "===== offline update (${mode})" | tee -a "${OUT}/summary.txt"
  # 5.5.17 as on the computers now (its dependencies from Arch and this repository).
  pacman -S --noconfirm --needed choutes-branding shim-signed >"${OUT}/deps-${mode}.log" 2>&1
  pacman -U --noconfirm ${old} >"${OUT}/install-${mode}.log" 2>&1 \
    || { echo "install of the old version failed" | tee -a "${OUT}/summary.txt"; tail -30 "${OUT}/install-${mode}.log"; rc_all=1; continue; }
  pacman -Q ${APPS} | tee -a "${OUT}/summary.txt"
  # What Software leaves for the restart (offline-prepare): the packages to update.
  rm -rf /var/lib/choutes/offline-update; install -d -m 755 /var/lib/choutes/offline-update
  if [[ "${mode}" == all ]]; then echo all; else printf '%s\n' ${APPS}; fi > /var/lib/choutes/offline-update/sync
  ln -sfn /var/lib/choutes/offline-update /system-update
  # The next start, after a restart or after a shutdown and power on: systemd's generator sees
  # /system-update and starts system-update.target, which starts choutes-offline-update.service.
  gen=$(mktemp -d)
  /usr/lib/systemd/system-generators/systemd-system-update-generator "${gen}" "${gen}" "${gen}" 2>&1 | tee -a "${OUT}/summary.txt"
  if [[ "$(readlink "${gen}/default.target")" == */system-update.target ]] \
     && [[ -e /usr/lib/systemd/system/system-update.target.wants/choutes-offline-update.service ]]; then
    echo "next start boots into system-update.target and runs choutes-offline-update: ok (${mode})" | tee -a "${OUT}/summary.txt"
  else echo "FAIL: the next start would not install the update (${mode})" | tee -a "${OUT}/summary.txt"; ls -la "${gen}" "${gen}"/* | tee -a "${OUT}/summary.txt"; rc_all=1; fi
  rm -rf "${gen}"
  # A shutdown must leave /system-update: only units of the update itself may touch it.
  touchers=$(grep -rls 'system-update' /usr/lib/systemd/system /etc/systemd/system --include='*.service' \
    | grep -v -e '/choutes-offline-update.service$' -e '/system-update-cleanup.service$' -e '\.wants/' || true)
  if [[ -z "${touchers}" ]]; then echo "no other unit touches /system-update at shutdown: ok (${mode})" | tee -a "${OUT}/summary.txt"
  else echo "FAIL: other units mention /system-update: ${touchers}" | tee -a "${OUT}/summary.txt"; rc_all=1; fi
  rm -f /var/log/choutes-offline-update.log /run/choutes-offline-update.lines
  env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/bin LANG=C.UTF-8 HOME=/root \
    setsid bash -c 'timeout 1200 /usr/lib/choutes/offline-update </dev/null' >"${OUT}/offline-${mode}.out" 2>&1
  echo "offline-update exit: $?" | tee -a "${OUT}/summary.txt"
  cp /var/log/choutes-offline-update.log "${OUT}/offline-${mode}.log" 2>/dev/null
  cp /var/lib/choutes/offline-update/result.json "${OUT}/result-${mode}.json" 2>/dev/null
  cat "${OUT}/result-${mode}.json" 2>/dev/null; echo
  ok=1
  for p in ${APPS}; do
    v=$(pacman -Q "$p" | awk '{print $2}'); echo "after: $p $v" | tee -a "${OUT}/summary.txt"
    [[ "$v" == "${EXPECT}" ]] || ok=0
  done
  for f in Store.qml SoftwareButton.qml ChoutesSheen.qml ChoutesButton.qml ChoutesFrame.qml ChoutesNavPane.qml Cleaner.qml choutes-secure-boot.svg; do
    [[ -f "/usr/share/choutes/apps/$f" ]] || { echo "missing /usr/share/choutes/apps/$f" | tee -a "${OUT}/summary.txt"; ok=0; }
  done
  # 5.5.19: Secure Boot in its own window, in the app menu; no longer in Software.
  for f in /usr/share/choutes/apps/SecureBoot.qml /usr/share/choutes/apps/SecureBootCard.qml /usr/bin/choutes-secure-boot \
           /usr/share/applications/choutes-secure-boot.desktop /usr/share/icons/hicolor/scalable/apps/choutes-secure-boot.svg \
           /usr/lib/choutes/secure-boot; do
    [[ -e "$f" ]] || { echo "missing $f" | tee -a "${OUT}/summary.txt"; ok=0; }
  done
  [[ "$(pacman -Qqo /usr/bin/choutes-secure-boot 2>/dev/null)" == choutes-store ]] \
    || { echo "FAIL: /usr/bin/choutes-secure-boot is not owned by choutes-store" | tee -a "${OUT}/summary.txt"; ok=0; }
  grep -q 'SecureBootCard' /usr/share/choutes/apps/Store.qml && { echo "FAIL: Software still has the Secure Boot card" | tee -a "${OUT}/summary.txt"; ok=0; }
  grep -q '"state": "ok"' "${OUT}/result-${mode}.json" 2>/dev/null || ok=0
  if [[ "${ok}" == 1 ]]; then echo "PASS (${mode})" | tee -a "${OUT}/summary.txt"
  else echo "FAIL (${mode})" | tee -a "${OUT}/summary.txt"; sed -n '1,200p' "${OUT}/offline-${mode}.log"; rc_all=1; fi
  # Back to the old version for the next round.
  [[ "${mode}" == choutes ]] && pacman -Rdd --noconfirm ${APPS} >/dev/null 2>&1
done

# The package check of the installed windows, as a user (every window, dark, light, accent).
chown -R wafiq: "${OUT}"
runuser -u wafiq -- env HOME=/home/wafiq QT_QPA_PLATFORM=offscreen XDG_RUNTIME_DIR=/tmp/rt-wafiq \
  bash -c 'mkdir -p -m 700 /tmp/rt-wafiq; timeout 900 /usr/lib/choutes/apps/choutes-apps --selftest "$0/selftest"' "${OUT}" \
  >"${OUT}/selftest.log" 2>&1
rc=$?
echo "selftest exit: ${rc}" | tee -a "${OUT}/summary.txt"; tail -5 "${OUT}/selftest.log"
[[ "${rc}" == 0 ]] || rc_all=1
tail -n 30 /var/log/choutes-warnings.log 2>/dev/null | tee "${OUT}/warnings.txt"
exit "${rc_all}"
