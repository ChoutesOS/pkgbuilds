#!/usr/bin/env bash
# Secure Boot test of the ChoutesOS boot chain in OVMF with Microsoft's keys, as on a real PC:
# shim (signed by Microsoft) -> GRUB (signed with a Machine Owner Key) -> Choutes Kernel (signed with
# the same key). The test key is made here for the test and thrown away; nothing real is used.
#   1. MOK enrolled, everything signed: the kernel must start with Secure Boot on
#   2. MOK not enrolled: shim must refuse GRUB
#   3. MOK enrolled, kernel not signed: GRUB must refuse the kernel
#   4. Secure Boot off (no keys): everything starts as before
set -uo pipefail
W="$(mkdir -p "${1:?work dir}" && cd "$1" && pwd)"; R="$W/results.txt"; : > "$R"; mkdir -p "$W/logs"
CODE_SB=/usr/share/OVMF/OVMF_CODE_4M.secboot.fd; VARS_MS=/usr/share/OVMF/OVMF_VARS_4M.ms.fd
CODE=/usr/share/OVMF/OVMF_CODE_4M.fd; VARS=/usr/share/OVMF/OVMF_VARS_4M.fd
ACCEL=tcg; [ -w /dev/kvm ] && ACCEL=kvm
pass() { echo "PASS  $*" | tee -a "$R"; }; fail() { echo "FAIL  $*" | tee -a "$R"; }

# The test Machine Owner Key (thrown away with the runner).
openssl req -new -x509 -newkey rsa:2048 -sha256 -days 2 -nodes -subj "/CN=ChoutesOS test MOK/" \
  -addext "extendedKeyUsage=codeSigning" -keyout "$W/mok.key" -out "$W/mok.pem" 2>/dev/null
openssl x509 -in "$W/mok.pem" -outform DER -out "$W/mok.der"
sbsign --key "$W/mok.key" --cert "$W/mok.pem" --output "$W/grubx64.signed.efi" "$W/grubx64.efi" >/dev/null
sbsign --key "$W/mok.key" --cert "$W/mok.pem" --output "$W/vmlinuz.signed" "$W/vmlinuz" >/dev/null

esp() {  # name grub kernel
  local d="$W/esp-$1"; rm -rf "$d"; mkdir -p "$d/EFI/BOOT" "$d/boot/grub/fonts"
  cp "$W/shim/shimx64.efi" "$d/EFI/BOOT/BOOTX64.EFI"; cp "$W/shim/mmx64.efi" "$d/EFI/BOOT/mmx64.efi"
  cp "$2" "$d/EFI/BOOT/grubx64.efi"; cp "$3" "$d/boot/vmlinuz"; cp "$W/initramfs.img" "$d/boot/initramfs.img"
  cp "$W/unicode.pf2" "$d/boot/grub/fonts/unicode.pf2"
  cat > "$d/boot/grub/grub.cfg" <<'CFG'
# Like grub-mkconfig makes it: modules, font, graphical terminal, then the kernel.
insmod part_gpt
insmod part_msdos
insmod fat
insmod gzio
insmod all_video
insmod gfxterm
insmod png
insmod search_fs_uuid
if loadfont unicode ; then echo "CHOUTES-GRUB: font loaded"; fi
set timeout=0
serial --unit=0 --speed=115200
terminal_output console serial
terminal_input console serial
CHOUTES-INSMODS
echo "CHOUTES-GRUB: started"
menuentry "ChoutesOS" {
  linux /boot/vmlinuz console=ttyS0 panic=-1 loglevel=7
  initrd /boot/initramfs.img
}
CFG
  # The modules that grub-mkconfig may load (build-grub-arch.sh), as on a real computer.
  if [[ -s "$W/insmods.txt" ]]; then
    sed -i "s/^CHOUTES-INSMODS$/$(sed 's/^/insmod /' "$W/insmods.txt" | tr '\n' ';' | sed 's/;$//; s/;/\\n/g')/" "$d/boot/grub/grub.cfg"
  else
    sed -i '/^CHOUTES-INSMODS$/d' "$d/boot/grub/grub.cfg"
  fi
  echo "$d"
}
boot() {  # name esp code vars timeout
  timeout "${5:-600}" qemu-system-x86_64 -accel "$ACCEL" -machine q35,smm=on -cpu max -m 2048 -nographic -no-reboot \
    -global driver=cfi.pflash01,property=secure,value=on \
    -drive if=pflash,format=raw,unit=0,readonly=on,file="$3" -drive if=pflash,format=raw,unit=1,file="$4" \
    -drive format=raw,file=fat:rw:"$2" > "$W/logs/$1.log" 2>&1
}
booted() { grep -q "CHOUTES-TEST: booted" "$W/logs/$1.log"; }

# 1. Microsoft keys + MOK enrolled
cp "$VARS_MS" "$W/vars-mok.fd"
virt-fw-vars --inplace "$W/vars-mok.fd" --add-mok 605dab50-e046-4300-abb6-3dd810dd8b23 "$W/mok.pem" \
  > "$W/logs/virt-fw-vars.log" 2>&1 || { cat "$W/logs/virt-fw-vars.log"; fail "could not enroll the test MOK into the variable store"; }
boot ok "$(esp ok "$W/grubx64.signed.efi" "$W/vmlinuz.signed")" "$CODE_SB" "$W/vars-mok.fd"
if booted ok && grep -q "CHOUTES-TEST: secureboot=1" "$W/logs/ok.log"; then pass "shim -> GRUB -> kernel, all signed with the MOK, starts with Secure Boot on"
else fail "signed chain did not start with Secure Boot on (logs/ok.log)"; fi
grep -q "prohibited by secure boot policy" "$W/logs/ok.log" \
  && fail "GRUB printed \"prohibited by secure boot policy\" (a module of the boot menu is not inside GRUB)" \
  || pass "the boot menu loads every module of grub-mkconfig without a Secure Boot error"
grep -q "CHOUTES-GRUB: font loaded" "$W/logs/ok.log" && pass "GRUB loads its font (loadfont unicode, as grub-mkconfig writes it) with Secure Boot on" || fail "GRUB loads no font with Secure Boot on (logs/ok.log)"
grep -E "CHOUTES-TEST: (lockdown|secureboot)" "$W/logs/ok.log" | tee -a "$R"
# 2. MOK not enrolled
cp "$VARS_MS" "$W/vars-nomok.fd"
boot nomok "$(esp nomok "$W/grubx64.signed.efi" "$W/vmlinuz.signed")" "$CODE_SB" "$W/vars-nomok.fd" 240
booted nomok && fail "GRUB started although its key is not enrolled" || pass "shim refuses GRUB when the MOK is not enrolled"
# 3. kernel not signed
cp "$W/vars-mok.fd" "$W/vars-unsigned.fd"
boot unsigned "$(esp unsigned "$W/grubx64.signed.efi" "$W/vmlinuz")" "$CODE_SB" "$W/vars-unsigned.fd" 240
booted unsigned && fail "an unsigned kernel started with Secure Boot on" || pass "GRUB refuses a kernel that is not signed"
# 4. Secure Boot off
cp "$VARS" "$W/vars-off.fd"
boot off "$(esp off "$W/grubx64.signed.efi" "$W/vmlinuz.signed")" "$CODE" "$W/vars-off.fd"
booted off && pass "with Secure Boot off the same files start as before" || fail "did not start with Secure Boot off (logs/off.log)"
# 5. What the Secure Boot setup of the Drivers app made (helper-test.sh): one FAT disk with the
# EFI partition and /boot, no boot entry, so the firmware starts EFI/BOOT/BOOTX64.EFI (shim).
names="ok nomok unsigned off"
if [ -d "$W/helper-esp" ]; then
  img="$W/helper-disk.img"; rm -f "$img"
  mkfs.vfat -C -i 1234ABCD "$img" 262144 >/dev/null && mcopy -s -i "$img" "$W"/helper-esp/* ::/
  cp "$VARS_MS" "$W/vars-helper.fd"
  virt-fw-vars --inplace "$W/vars-helper.fd" --add-mok 605dab50-e046-4300-abb6-3dd810dd8b23 "$W/helper-mok.pem" >/dev/null 2>&1
  timeout 600 qemu-system-x86_64 -accel "$ACCEL" -machine q35,smm=on -cpu max -m 2048 -nographic -no-reboot \
    -global driver=cfi.pflash01,property=secure,value=on \
    -drive if=pflash,format=raw,unit=0,readonly=on,file="$CODE_SB" -drive if=pflash,format=raw,unit=1,file="$W/vars-helper.fd" \
    -drive format=raw,file="$img" > "$W/logs/helper.log" 2>&1
  if grep -q "started from the Secure Boot setup" "$W/logs/helper.log" && booted helper && grep -q "CHOUTES-TEST: secureboot=1" "$W/logs/helper.log"; then
    pass "the files of the Secure Boot setup start the kernel with Secure Boot on"
  else fail "the files of the Secure Boot setup did not start with Secure Boot on (logs/helper.log)"; fi
  grep -q "prohibited by secure boot policy" "$W/logs/helper.log" \
    && fail "the GRUB of the Secure Boot setup printed \"prohibited by secure boot policy\" (logs/helper.log)" \
    || pass "the GRUB of the Secure Boot setup starts without a Secure Boot error"
  names="$names helper"
  # 6. The installer's folder (EFI/Choutes-Project) that the setup converted, started as its boot
  # entry starts it: shim from that folder, then the signed GRUB beside it, with Secure Boot on.
  # 7. A firmware that still starts that folder's grubx64.efi itself, with Secure Boot off: the
  # computer must start as before (never unbootable with Secure Boot off).
  if [ -f "$W/helper-esp/EFI/Choutes-Project/shimx64.efi" ]; then
    one() {  # name loader-file grub-file vars code
      local d="$W/esp-$1" img="$W/$1-disk.img"; rm -rf "$d" "$img"; cp -r "$W/helper-esp" "$d"
      rm -rf "$d/EFI/BOOT"; mkdir -p "$d/EFI/BOOT"; cp "$2" "$d/EFI/BOOT/BOOTX64.EFI"
      [ -n "$3" ] && cp "$3" "$d/EFI/BOOT/grubx64.efi"
      cp "$W/helper-esp/EFI/Choutes-Project/mmx64.efi" "$d/EFI/BOOT/mmx64.efi"
      mkfs.vfat -C -i 1234ABCD "$img" 262144 >/dev/null && mcopy -s -i "$img" "$d"/* ::/
      timeout 600 qemu-system-x86_64 -accel "$ACCEL" -machine q35,smm=on -cpu max -m 2048 -nographic -no-reboot \
        -global driver=cfi.pflash01,property=secure,value=on \
        -drive if=pflash,format=raw,unit=0,readonly=on,file="$5" -drive if=pflash,format=raw,unit=1,file="$4" \
        -drive format=raw,file="$img" > "$W/logs/$1.log" 2>&1
    }
    cp "$W/vars-helper.fd" "$W/vars-installer.fd"
    one installer "$W/helper-esp/EFI/Choutes-Project/shimx64.efi" "$W/helper-esp/EFI/Choutes-Project/grubx64.efi" "$W/vars-installer.fd" "$CODE_SB"
    booted installer && grep -q "CHOUTES-TEST: secureboot=1" "$W/logs/installer.log" \
      && pass "the installer's folder after the setup (shim, then its GRUB) starts with Secure Boot on" \
      || fail "the installer's folder after the setup did not start with Secure Boot on (logs/installer.log)"
    cp "$VARS" "$W/vars-grubonly.fd"
    one grubonly "$W/helper-esp/EFI/Choutes-Project/grubx64.efi" "" "$W/vars-grubonly.fd" "$CODE"
    booted grubonly && pass "with Secure Boot off, the setup's GRUB started without shim still starts the computer" \
      || fail "the setup's GRUB started without shim did not start with Secure Boot off (logs/grubonly.log)"
    names="$names installer grubonly"
  fi
fi
for n in $names; do
  echo "== $n"; sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' "$W/logs/$n.log" | tr -cd '[:print:]\n' | tr -s ' ' | grep -av '^ *$' \
    | grep -avE '^[─│┌┐└┘ ]*$' | head -60 || true
done
! grep -q '^FAIL' "$R"
