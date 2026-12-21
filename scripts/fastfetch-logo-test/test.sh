#!/bin/bash
# Builds choutes-settings and choutes-apps (no deps, no signing), checks the package contents,
# installs the fastfetch files from the package, and runs fastfetch in a pseudo terminal.
set -u
fails=0
pass(){ echo "PASS: $*"; }
fail(){ echo "FAIL: $*"; fails=$((fails+1)); }
useradd -m builder 2>/dev/null
mkdir -p /tmp/out; chown -R builder: "$GITHUB_WORKSPACE" /tmp/out
for p in choutes-settings choutes-apps; do
  runuser -u builder -- bash -c "cd packages/$p && PKGDEST=/tmp/out makepkg --nodeps --force --noconfirm --skipinteg >/tmp/build-$p.log 2>&1" \
    && pass "$p builds" || { fail "$p build"; tail -40 /tmp/build-$p.log; }
  runuser -u builder -- bash -c "cd packages/$p && makepkg --verifysource --noconfirm >/tmp/verify-$p.log 2>&1" \
    && pass "$p sha256sums" || { fail "$p sha256sums"; tail -20 /tmp/verify-$p.log; }
done
ls -l /tmp/out
S=$(ls /tmp/out/choutes-settings-0.19.0-31-any.pkg.tar.zst)
mkdir -p /tmp/s && bsdtar -xf "$S" -C /tmp/s
[[ -f /tmp/s/usr/share/choutes/fastfetch/logo.txt ]] && pass "logo.txt in package" || fail "logo.txt missing"
[[ ! -e /tmp/s/usr/share/choutes/fastfetch/logo.png ]] && pass "no logo.png" || fail "logo.png still there"
grep -q "^depend = imagemagick\|^depend = chafa" /tmp/s/.PKGINFO && fail "imagemagick/chafa still depends" || pass "no imagemagick/chafa dependency"
A=$(ls /tmp/out/choutes-app-base-5.5.10-1-any.pkg.tar.zst)
mkdir -p /tmp/a && bsdtar -xf "$A" -C /tmp/a
q=$(grep -rl "WhatsNew" /tmp/a/usr | grep qml$ | head -1)
grep -q 'github.com/ChoutesOS/ChoutesOS/issues' "$q" && ! grep -qi 'github.com/Choutes-Project' "$q" && pass "GitHub button -> ChoutesOS ($q)" || fail "GitHub button url"
grep -rIl "github.com/Choutes-Project" /tmp/a /tmp/s && fail "Choutes-Project github link in packages" || pass "no Choutes-Project github links in packages"
cp -a /tmp/s/etc/xdg/fastfetch /etc/xdg/; mkdir -p /usr/share/choutes; cp -a /tmp/s/usr/share/choutes/fastfetch /usr/share/choutes/
useradd -m tester
runuser -u tester -- env TERM=xterm-256color COLUMNS=110 LINES=40 script -qec "stty cols 110 rows 40; fastfetch" /tmp/ff.raw >/dev/null 2>&1
echo "== fastfetch (text) =="; sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' /tmp/ff.raw
grep -q '#####' /tmp/ff.raw && pass "text logo shown" || fail "logo not shown"
grep -q '38;2;155;107;250' /tmp/ff.raw && pass "purple colour used" || fail "purple colour"
grep -q '38;2;228;220;255' /tmp/ff.raw && pass "white colour used" || fail "white colour"
runuser -u tester -- fastfetch --pipe 2>&1 | head -5
echo "== raw base64 =="; base64 -w0 /tmp/ff.raw; echo; echo "== end raw =="
echo "fails=$fails"; exit $fails
