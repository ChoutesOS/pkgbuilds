#!/usr/bin/env bash
# The key enrollment of the Secure Boot setup, end to end in OVMF, as a person does it on a real PC:
#   1. ChoutesOS runs `secure-boot enroll` (the real helper and the real mokutil): shim is asked to
#      enroll this computer's key with the ChoutesOS password.
#   2. At the restart shim opens MokManager: Enroll MOK, Continue, Yes, a wrong password first
#      (refused), then "choutesproject", Reboot. The keys are typed on the serial console.
#   3. ChoutesOS starts again: the key is enrolled (mokutil --list-enrolled, secure-boot status).
#   4. The same firmware variables with Microsoft's keys and Secure Boot on: shim -> GRUB ->
#      kernel, all signed with the enrolled key, start with Secure Boot on.
# Only a throw-away test key is used.
#   mokmanager-test.sh WORKDIR   (WORKDIR has shim/, grubx64.efi, vmlinuz, choutes-secure-boot)
# Needs on the runner: qemu-system-x86, ovmf, sbsigntool, busybox-static, cpio, mokutil, openssl,
# python3, mtools, dosfstools and virt-fw-vars.
set -uo pipefail
W="$(cd "${1:?work dir}" && pwd)"; M="$W/mok-e2e"; rm -rf "$M"; mkdir -p "$M/logs"
R="$W/mokmanager-results.txt"; : > "$R"
pass() { echo "PASS  $*" | tee -a "$R"; }; fail() { echo "FAIL  $*" | tee -a "$R"; }
CODE_SB=/usr/share/OVMF/OVMF_CODE_4M.secboot.fd; VARS_EMPTY=/usr/share/OVMF/OVMF_VARS_4M.fd
ACCEL=tcg; [ -w /dev/kvm ] && ACCEL=kvm
PASSWORD="$(sed -n 's/^MOK_PASSWORD=\([a-z0-9]*\).*/\1/p' "$W/choutes-secure-boot")"
[[ "$PASSWORD" == choutesproject ]] && pass "the helper's MokManager password is choutesproject" || fail "the helper's password is \"$PASSWORD\""

# The test key, GRUB and the kernel signed with it (as the helper's prepare does).
openssl req -new -x509 -newkey rsa:2048 -sha256 -days 2 -nodes -subj "/CN=ChoutesOS MOK test/" \
  -addext "extendedKeyUsage=codeSigning" -keyout "$M/MOK.priv" -outform DER -out "$M/MOK.der" 2>/dev/null
openssl x509 -inform DER -in "$M/MOK.der" -out "$M/MOK.pem"
FP="$(openssl x509 -inform DER -in "$M/MOK.der" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g' | tr 'A-F' 'a-f')"
sbsign --key "$M/MOK.priv" --cert "$M/MOK.pem" --output "$M/grubx64.efi" "$W/grubx64.efi" >/dev/null 2>&1
sbsign --key "$M/MOK.priv" --cert "$M/MOK.pem" --output "$M/vmlinuz" "$W/vmlinuz" >/dev/null 2>&1

# A small ChoutesOS for the test: busybox, bash, openssl, mokutil and the helper, with the state
# that prepare leaves (the key and the setup record).
ir="$M/initramfs"; mkdir -p "$ir"/{bin,proc,sys,dev,tmp,run,usr/lib/choutes,state/mok,etc}
cp /bin/busybox "$ir/bin/busybox"
for prog in bash openssl mokutil install od; do   # GNU tools, as on ChoutesOS
  p="$(command -v $prog)"; cp "$p" "$ir/bin/$prog"
  ldd "$p" | grep -oE '/[^ ]+' | while read -r lib; do mkdir -p "$ir$(dirname "$lib")"; cp -L "$lib" "$ir$lib"; done
done
mkdir -p "$ir/usr/bin"; ln -s /bin/bash "$ir/usr/bin/bash"   # the helper starts with #!/usr/bin/bash
cp "$W/choutes-secure-boot" "$ir/usr/lib/choutes/secure-boot"; chmod 755 "$ir/usr/lib/choutes/secure-boot"
cp "$M/MOK.der" "$ir/state/mok/MOK.der"
printf 'ESP=/boot/efi\nDIR=EFI/ChoutesOS\nFALLBACK=yes\nFINGERPRINT=%s\nUNSIGNED=0\n' "$FP" > "$ir/state/choutes-setup"
cat > "$ir/init" <<'INIT'
#!/bin/busybox sh
/bin/busybox --install -s /bin
mount -t proc p /proc; mount -t sysfs s /sys; mount -t devtmpfs d /dev; mount -t tmpfs t /tmp
mount -t efivarfs e /sys/firmware/efi/efivars
echo "CHOUTES-TEST: booted"
export CHOUTES_SB_STATE=/state PATH=/bin
stage="$(sed -n 's/.*choutes.stage=\([a-z]*\).*/\1/p' /proc/cmdline)"
if [ "$stage" = enroll ]; then
  echo "CHOUTES-TEST: enroll output: $(/usr/lib/choutes/secure-boot enroll 2>&1 | tr '\n' ' ')"
  echo "CHOUTES-TEST: list-new $(mokutil --list-new 2>&1 | sed -n 's/.*SHA1 Fingerprint: *//p' | tr -d ': ' | tr 'A-F' 'a-f')"
else
  echo "CHOUTES-TEST: enrolled $(mokutil --list-enrolled 2>&1 | sed -n 's/.*SHA1 Fingerprint: *//p' | tr -d ': ' | tr 'A-F' 'a-f' | tr '\n' ' ')"
  echo "CHOUTES-TEST: status $(/usr/lib/choutes/secure-boot status 2>&1 | grep -E '^(key|secureboot)=' | tr '\n' ' ')"
  if dmesg | grep -q "Secure boot enabled"; then echo "CHOUTES-TEST: secureboot=1"; else echo "CHOUTES-TEST: secureboot=0"; fi
fi
sync; poweroff -f
INIT
chmod +x "$ir/init"
(cd "$ir" && find . | cpio -o -H newc --quiet) > "$M/initramfs.img"

disk() {  # stage: one FAT disk with shim as the fallback file, GRUB and the kernel
  local d="$M/esp-$1" img="$M/disk-$1.img"; rm -rf "$d" "$img"; mkdir -p "$d/EFI/BOOT" "$d/boot/grub"
  cp "$W/shim/shimx64.efi" "$d/EFI/BOOT/BOOTX64.EFI"; cp "$W/shim/mmx64.efi" "$d/EFI/BOOT/mmx64.efi"
  cp "$M/grubx64.efi" "$d/EFI/BOOT/grubx64.efi"; cp "$M/vmlinuz" "$d/boot/vmlinuz"; cp "$M/initramfs.img" "$d/boot/initramfs.img"
  cat > "$d/boot/grub/grub.cfg" <<CFG
set timeout=0
serial --unit=0 --speed=115200
terminal_output console serial
terminal_input console serial
menuentry "ChoutesOS" {
  linux /boot/vmlinuz console=ttyS0 panic=-1 loglevel=7 choutes.stage=$1
  initrd /boot/initramfs.img
}
CFG
  mkfs.vfat -C "$img" 262144 >/dev/null && mcopy -s -i "$img" "$d"/* ::/
  echo "$img"
}
qemu() {  # name disk vars [extra...]
  timeout 600 qemu-system-x86_64 -accel "$ACCEL" -machine q35,smm=on -cpu max -m 2048 -display none -no-reboot \
    -serial stdio -monitor none -global driver=cfi.pflash01,property=secure,value=on \
    -drive if=pflash,format=raw,unit=0,readonly=on,file="$CODE_SB" -drive if=pflash,format=raw,unit=1,file="$3" \
    -drive format=raw,file="$2"
}
clean() { sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' "$1" | tr -cd '[:print:]\n' | tr -s ' '; }

# 1. ChoutesOS asks shim to enroll the key (no Microsoft keys yet: Secure Boot is off, as before
#    the user turns it on).
cp "$VARS_EMPTY" "$M/vars.fd"
qemu enroll "$(disk enroll)" "$M/vars.fd" < /dev/null > "$M/logs/1-enroll.log" 2>&1
clean "$M/logs/1-enroll.log" | grep "CHOUTES-TEST" | tee -a "$R"
grep -q "CHOUTES-TEST: enroll output:.*enroll=requested" "$M/logs/1-enroll.log" && pass "secure-boot enroll asks shim to enroll the key" || fail "secure-boot enroll did not ask (logs/1-enroll.log)"
grep -q "CHOUTES-TEST: list-new $FP" "$M/logs/1-enroll.log" && pass "mokutil lists the key as waiting for the restart" || fail "the key is not waiting in MokNew"

# 2. MokManager at the restart, driven on the serial console.
img="$(disk check)"
python3 - "$CODE_SB" "$M/vars.fd" "$img" "$ACCEL" "$PASSWORD" "$M/logs/2-mokmanager.log" <<'PY' | tee -a "$R"
import os, re, select, subprocess, sys, time
code, vars_, img, accel, password, log = sys.argv[1:]
q = subprocess.Popen(["qemu-system-x86_64", "-accel", accel, "-machine", "q35,smm=on", "-cpu", "max", "-m", "2048",
                      "-display", "none", "-no-reboot", "-serial", "stdio", "-monitor", "none",
                      "-global", "driver=cfi.pflash01,property=secure,value=on",
                      "-drive", f"if=pflash,format=raw,unit=0,readonly=on,file={code}",
                      "-drive", f"if=pflash,format=raw,unit=1,file={vars_}", "-drive", f"format=raw,file={img}"],
                     stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
raw, out = open(log, "wb"), ""
def read(seconds):
    global out
    end = time.time() + seconds
    while time.time() < end:
        r, _, _ = select.select([q.stdout], [], [], 0.2)
        if r:
            chunk = os.read(q.stdout.fileno(), 65536)
            if not chunk: return
            raw.write(chunk); raw.flush()
            out += re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", " ", chunk.decode("latin-1"))
def wait(text, seconds=180, since=None):
    """Waits until text is on the screen, counting from since (the screen before the last keys)."""
    start = mark if since is None else since
    end = time.time() + seconds
    while time.time() < end:
        if text.lower() in out[start:].lower(): return True
        if q.poll() is not None: return False
        read(1)
    return False
mark = 0
def keys(*seq, pause=1.2, new=True):
    global mark
    if new: mark = len(out)
    for k in seq:
        q.stdin.write(k.encode()); q.stdin.flush(); read(pause)
DOWN, ENTER = "\x1b[B", "\r"
def step(ok, text):
    print(("PASS  " if ok else "FAIL  ") + text, flush=True)
    if not ok:
        q.kill(); print("---- last screen ----\n" + out[-3000:]); sys.exit(1)
# With the timeout of the helper (mokutil --timeout -1) MokManager opens its menu at once; older
# shims first show "Press any key to perform MOK management".
step(wait("MOK management"), "shim opens MokManager at the restart")
read(2)
if "press any key" in out.lower() and "enroll mok" not in out.lower():
    keys(" ", pause=3)
step(wait("Enroll MOK", 60), "MokManager offers Enroll MOK")
keys(DOWN, ENTER, pause=3)                                 # Continue boot -> Enroll MOK
step(wait("View key", 60), "the key to enroll is shown")
keys(DOWN, ENTER, pause=3)                                 # View key 0 -> Continue
step(wait("Enroll the key", 60), "MokManager asks: Enroll the key(s)?")
keys(DOWN, ENTER, pause=3)                                 # No -> Yes
step(wait("Password", 60), "MokManager asks for the password")
keys(*"CH0UT3S", pause=0.3); keys(ENTER, pause=4, new=False)      # a wrong password first
step(wait("Password doesn't match", 60), "a wrong password (CH0UT3S) is refused")
keys(ENTER, pause=3)                                                # closes the error message
step(wait("Password:", 60), "MokManager asks for the password again")
keys(*password, pause=0.3); keys(ENTER, pause=4, new=False)
step(wait("Reboot", 90) and "doesn't match" not in out[mark:].lower(), "the password choutesproject is accepted")
keys(ENTER, pause=3)
try: q.wait(60)
except subprocess.TimeoutExpired: q.kill()
read(1); raw.close()
PY
[[ ${PIPESTATUS[0]} == 0 ]] || fail "MokManager did not enroll the key with the password (logs/2-mokmanager.log)"

# 3. ChoutesOS again: the key is enrolled.
qemu check "$img" "$M/vars.fd" < /dev/null > "$M/logs/3-check.log" 2>&1
clean "$M/logs/3-check.log" | grep "CHOUTES-TEST" | tee -a "$R"
grep -q "CHOUTES-TEST: enrolled.*$FP" "$M/logs/3-check.log" && pass "after MokManager the key is enrolled (mokutil --list-enrolled)" || fail "the key is not enrolled (logs/3-check.log)"
grep -q "CHOUTES-TEST: status.*key=enrolled" "$M/logs/3-check.log" && pass "secure-boot status says key=enrolled" || fail "secure-boot status"

# 4. Microsoft's keys and Secure Boot on, with the key that MokManager enrolled.
cp "$M/vars.fd" "$M/vars-sb.fd"
virt-fw-vars --inplace "$M/vars-sb.fd" --enroll-microsoft --secure-boot > "$M/logs/virt-fw-vars.log" 2>&1 || fail "virt-fw-vars --enroll-microsoft"
qemu sb "$img" "$M/vars-sb.fd" < /dev/null > "$M/logs/4-secureboot.log" 2>&1
clean "$M/logs/4-secureboot.log" | grep "CHOUTES-TEST" | tee -a "$R"
grep -q "CHOUTES-TEST: secureboot=1" "$M/logs/4-secureboot.log" && grep -q "CHOUTES-TEST: enrolled.*$FP" "$M/logs/4-secureboot.log" \
  && grep -q "CHOUTES-TEST: status.*secureboot=on key=enrolled" "$M/logs/4-secureboot.log" \
  && pass "with Secure Boot on, shim -> GRUB -> kernel start with the key that MokManager enrolled" \
  || fail "did not start with Secure Boot on (logs/4-secureboot.log)"
for f in "$M"/logs/*.log; do echo "== $(basename "$f")"; clean "$f" | grep -av '^ *$' | tail -25; done
! grep -q '^FAIL' "$R"
