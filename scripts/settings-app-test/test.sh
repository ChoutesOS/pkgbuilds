#!/usr/bin/env bash
# Test of Settings (choutes-system-settings), in an Arch container: build it, install it
# with the ChoutesOS applications, look for system updates with the update helper as a user,
# ask the search for common words, then open every page and keep a picture of each with the
# memory it used.
# Usage: test.sh SOURCE_DIR OUT_DIR
set -euo pipefail
SRC="$1"; OUT="$2"
mkdir -p "${OUT}/pages"
pacman-key --init >/dev/null 2>&1
pacman-key --add "${SRC}/packages/choutes-keyring/choutes.gpg" >/dev/null 2>&1
while IFS=: read -r fpr _; do
  [[ -n "${fpr}" && "${fpr}" != \#* ]] && pacman-key --lsign-key "${fpr}" >/dev/null 2>&1
done < "${SRC}/packages/choutes-keyring/choutes-trusted"
grep -q '^\[multilib\]' /etc/pacman.conf || printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> /etc/pacman.conf
cat >> /etc/pacman.conf <<'CONF'

[choutes]
Server = https://github.com/ChoutesOS/packages/releases/download/repo-$arch
Server = https://packages.choutes.com/$arch
CONF
pacman -Syu --noconfirm --needed base-devel cmake extra-cmake-modules ninja git fakeroot noto-fonts \
  breeze-icons plasma-integration plasma-workspace kcmutils dbus time ufw choutes-app-base >/dev/null
mapfile -t deps < <(cd "${SRC}/packages/choutes-system-settings" && bash -c 'source PKGBUILD; printf "%s\n" "${depends[@]}"')
pacman -S --noconfirm --needed "${deps[@]}" >/dev/null
# as choutes-settings leaves it on every computer: the firewall on
sed -i 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
# as on every ChoutesOS computer: the name of the system comes from choutes-release
install -Dm644 "${SRC}/packages/choutes-release/os-release" /usr/share/choutes/os-release
# packages of a Test build (Choutes Wine), when the run was given one
if compgen -G "${SRC}/extra-packages/choutes-wine-*.pkg.tar.zst" >/dev/null; then
  # a fresh container has jack2; ChoutesOS PCs already have pipewire-jack
  pacman -U --noconfirm --ask 4 "${SRC}"/extra-packages/choutes-wine-*.pkg.tar.zst | tail -3
  /opt/choutes-wine/bin/wine --version
fi

echo "== build"
useradd -m builder
cp -r "${SRC}/packages/choutes-system-settings" /tmp/build
chown -R builder: /tmp/build
runuser -u builder -- bash -c "cd /tmp/build && makepkg --nodeps --force --noconfirm --clean" >/tmp/build.log 2>&1 \
  || { tail -60 /tmp/build.log; exit 1; }
echo "== files another package already owns"
owned=0
while read -r f; do
  [[ "${f}" == .* || "${f}" == */ ]] && continue
  if o="$(pacman -Qqo "/${f}" 2>/dev/null)" && [[ "${o}" != systemsettings && "${o}" != choutes-system-settings ]]; then
    echo "  /${f} is owned by ${o}"; owned=$((owned + 1))
  fi
done < <(bsdtar -tf /tmp/build/choutes-system-settings-*.pkg.tar.zst)
echo "files owned by another package: ${owned}"
pacman -U --noconfirm --ask 4 /tmp/build/choutes-system-settings-*.pkg.tar.zst >/dev/null
pacman -Q choutes-system-settings choutes-app-base

run() {   # run COMMAND...: as the user, in a session bus, without a screen
  runuser -u builder -- env HOME=/home/builder XDG_RUNTIME_DIR=/tmp/xdg-builder \
    QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=kde QT_QUICK_BACKEND=software "$@"
}
install -d -o builder -m 700 /tmp/xdg-builder
# the icon theme a desktop session would give the app
install -d -o builder /home/builder/.config
printf '[Icons]\nTheme=breeze-dark\n' > /home/builder/.config/kdeglobals
chown builder: /home/builder/.config/kdeglobals

echo "== Settings > Updates: the update helper looks for system updates"
run dbus-run-session -- /usr/libexec/choutes-settings/update check-now || echo "check-now exit $?"
state=/home/builder/.local/state/choutes/settings-update.json
python3 - "${state}" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
print("phase", s.get("phase"), "updates", s.get("count"), "error", s.get("error"))
for p in s.get("pending", [])[:8]:
    print(" ", p["name"], p["from"], "->", p["to"], p["origin"], p["kind"])
assert s.get("phase") in ("idle", "ready"), "the check failed"
assert s.get("lastCheck"), "no time of the check"
PY

echo "== search: each word finds its setting"
cat > /tmp/search.sh <<'SH'
# every word in one session: the runner stays up between words
fails=0
for q in wifi bluetooth volume wallpaper firewall update battery time \
         "kertas dinding" "kata laluan" bunyi kecerahan "kemas kini" bateri rangkaian \
         cuaca "jaga bateri" wine "aplikasi windows" pemacu "secure boot"; do
  got="$(gdbus call --session --dest org.choutes.settings.runner \
          --object-path /runner --method org.kde.krunner1.Match "${q}" 2>&1 || true)"
  first="$(grep -oE "\('[^']+', '[^']+'" <<<"${got}" | head -3 | sed "s/('//; s/', '/ = /; s/'$//" | paste -sd ';' -)"
  echo "${q}: ${first:-NOTHING}"
  [[ -n "${first}" ]] || fails=$((fails + 1))
done
echo "words that found nothing: ${fails}"
pkill -f choutes-settings-runner || true
SH
run dbus-run-session -- bash /tmp/search.sh

echo "== every page: a picture and its memory"
mapfile -t pages < <(python3 - "${SRC}/packages/choutes-system-settings/app/data/layout.json" <<'PY'
import json, sys
def walk(o):
    if isinstance(o, dict):
        if "id" in o:
            yield o["id"]
        for v in o.values():
            yield from walk(v)
    elif isinstance(o, list):
        for v in o:
            yield from walk(v)
seen = []
for i in walk(json.load(open(sys.argv[1]))):
    if i not in seen:
        seen.append(i)
print("\n".join(["home"] + seen))
PY
)
bad=0
for p in "${pages[@]}"; do
  f="${OUT}/pages/${p//\//_}.png"
  rm -f /tmp/shot.png
  run env CHOUTES_SETTINGS_SHOT=/tmp/shot.png CHOUTES_SETTINGS_SHOT_DELAY=3500 dbus-run-session -- \
    /usr/bin/time -f '%M' -o /tmp/mem timeout 25 choutes-settings --page "${p}" >/tmp/page.log 2>&1 || true
  if [[ -f /tmp/shot.png ]]; then
    cp /tmp/shot.png "${f}"
    echo "page ${p}: ok $(( $(tail -1 /tmp/mem) / 1024 )) MB"
  else
    bad=$((bad + 1))
    echo "page ${p}: NO PICTURE"; grep -iv 'dbus\|portal' /tmp/page.log | tail -5
  fi
done
echo "pages without a picture: ${bad}"

echo "== Settings > Updates: each state of a system update"
cp "${state}" /tmp/state.real
for st in available downloading ready; do
  python3 - "${state}" "${st}" <<'PY'
import json, sys, time
path, st = sys.argv[1], sys.argv[2]
rows = [{"name": n, "from": a, "to": b, "origin": "ChoutesOS", "kind": "system", "size": z, "restart": True}
        for n, a, b, z in (("choutes-plasma-theme", "0.21.1-3", "0.21.1-4", 4200000),
                           ("choutes-settings", "0.19.0-40", "0.19.0-41", 9100000),
                           ("choutes-terminal", "", "1.0.0-1", 3500000))]
total = sum(r["size"] for r in rows)
s = {"version": 2, "phase": "idle", "pending": rows, "count": 3, "lastCheck": int(time.time()),
     "needsRestart": False, "totalBytes": total, "checkedEverything": True, "error": {}}
if st == "downloading":
    s.update(phase="downloading", downloadedBytes=total // 2)
if st == "ready":
    s.update(phase="ready", needsRestart=True, downloadedBytes=total)
json.dump(s, open(path, "w"))
PY
  chown builder: "${state}"
  rm -f /tmp/shot.png
  run env CHOUTES_SETTINGS_SHOT=/tmp/shot.png CHOUTES_SETTINGS_SHOT_DELAY=3500 dbus-run-session -- \
    timeout 25 choutes-settings --page update >/dev/null 2>&1 || true
  [[ -f /tmp/shot.png ]] && cp /tmp/shot.png "${OUT}/pages/update-state-${st}.png" && echo "update state ${st}: ok"
done
cp /tmp/state.real "${state}"; chown builder: "${state}"

echo "== Beta: the ChoutesOS packages come from beta/x86_64 and its own database"
mkdir -p /tmp/betadb/sync
cat > /tmp/beta-pacman.conf <<'CONF'
[options]
DBPath = /tmp/betadb
Architecture = x86_64
SigLevel = Never
[choutes]
Server = https://packages.choutes.com/beta/$arch
Server = https://packages.choutes.com/$arch
CONF
if pacman --config /tmp/beta-pacman.conf -Sy >/dev/null 2>&1; then
  pacman --config /tmp/beta-pacman.conf -Sddp --print-format '%n %v %l' \
    choutes-settings choutes-terminal choutes-plasma-theme 2>&1 | sed 's/^/beta: /' || true
else
  echo "beta database not reachable"
fi

echo "== update channel: Beta and back to Stable"
list=/etc/pacman.d/choutes-mirrorlist
[[ -f "${list}" ]] || install -Dm644 "${SRC}/packages/choutes-release/choutes-mirrorlist" "${list}"
cp "${list}" /tmp/mirrorlist.before
/usr/libexec/choutes-settings/update-channel beta
grep -q '^Server = https://packages.choutes.com/beta/\$arch' "${list}" || { echo "no Beta server"; exit 1; }
[[ "$(/usr/libexec/choutes-settings/update-channel status)" == beta ]]
# the Beta mirror is reachable and has the ChoutesOS database
curl -fsSIL "https://packages.choutes.com/beta/x86_64/choutes.db" | grep -i '^HTTP' | tail -1 || echo "beta database not reachable yet"
for p in update/insider update; do
  rm -f /tmp/shot.png
  run env CHOUTES_SETTINGS_SHOT=/tmp/shot.png CHOUTES_SETTINGS_SHOT_DELAY=3500 dbus-run-session -- \
    timeout 25 choutes-settings --page "${p}" >/dev/null 2>&1 || true
  [[ -f /tmp/shot.png ]] && cp /tmp/shot.png "${OUT}/pages/beta-${p//\//_}.png" && echo "beta page ${p}: ok"
done
/usr/libexec/choutes-settings/update-channel stable
cmp -s /tmp/mirrorlist.before "${list}" && echo "Stable: the mirror list is as it was"
! /usr/libexec/choutes-settings/update-channel dev 2>/dev/null || { echo "dev accepted"; exit 1; }

# the pictures also go into the log, small, for readers that can't download artifacts
pacman -S --noconfirm --needed imagemagick >/dev/null 2>&1
mkdir -p /tmp/small
for f in "${OUT}"/pages/*.png; do
  [[ -f "${f}" ]] && magick "${f}" -resize '900x>' -quality 60 "/tmp/small/$(basename "${f%.png}").jpg"
done
tar -C /tmp/small -cf - . | base64 -w 120 | sed 's/^/SHOTS64 /'
