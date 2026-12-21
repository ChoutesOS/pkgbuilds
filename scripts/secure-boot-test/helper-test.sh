#!/usr/bin/bash
# Runs /usr/lib/choutes/secure-boot (choutes-secure-boot) in an Arch Linux container as on a
# ChoutesOS computer: the firmware commands (efibootmgr, mokutil, bootctl) are stand-ins that
# record what they were asked; GRUB, sbsign and openssl are the real ones. The EFI partition and
# /boot it makes are then started in QEMU with Secure Boot on (shim-chain-test.sh, case helper).
#   helper-test.sh WORKDIR   (WORKDIR has shim/, vmlinuz, initramfs.img, unicode.pf2)
set -uo pipefail
W="$1"; R="$W/helper-results.txt"; : > "$R"
pass() { echo "PASS  $*" | tee -a "$R"; }; fail() { echo "FAIL  $*" | tee -a "$R"; }
if command -v pacman >/dev/null; then
  pacman -Sy --noconfirm --needed grub sbsigntools openssl diffutils >/dev/null 2>&1 || { echo "pacman failed"; exit 1; }
fi
install -Dm755 "$W/choutes-grub-image" /usr/lib/choutes/grub-image
install -Dm755 "$W/choutes-secure-boot" /usr/lib/choutes/secure-boot
S=/w-stub; mkdir -p "$S/bin" "$S/sysefi/efivars"; echo 64 > "$S/sysefi/fw_platform_size"; : > "$S/calls"
ESP=/espdisk; rm -rf "$ESP"; mkdir -p "$ESP/EFI/BOOT" "$ESP/EFI/Choutes-Project" "$ESP/EFI/choutes-other" "$ESP/EFI/Microsoft/Boot"
# The installer's GRUB (grub-install --bootloader-id=Choutes-Project): it finds /boot by its UUID
# and loads its modules from the disk, which Secure Boot forbids. Like grub-install, only the
# modules that find /boot: no normal.mod, so no "GNU GRUB" text in it (the 5.5.6 bug on real PCs).
# installEFIFallback copies it to the fallback file.
printf 'search.fs_uuid 1234-ABCD root\nset prefix=($root)/boot/grub\n' > /tmp/load.cfg
grub-mkimage -O x86_64-efi -c /tmp/load.cfg -p /boot/grub -o "$ESP/EFI/Choutes-Project/grubx64.efi" part_gpt fat search_fs_uuid
! grep -aq "GNU GRUB" "$ESP/EFI/Choutes-Project/grubx64.efi" && pass "the installer's GRUB is made like grub-install (no GNU GRUB text)" || fail "installer GRUB has normal.mod"
cp "$ESP/EFI/Choutes-Project/grubx64.efi" "$ESP/EFI/BOOT/BOOTX64.EFI"
cp "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/old-bootx64.efi"; cp "$ESP/EFI/Choutes-Project/grubx64.efi" "$W/old-installer-grub.efi"
# Another system's GRUB with "choutes" in its folder name (another /boot): left as it is.
grub-mkimage -O x86_64-efi -p /boot/grub -o "$ESP/EFI/choutes-other/grubx64.efi" normal part_gpt fat
cp "$ESP/EFI/choutes-other/grubx64.efi" "$W/other-grub.efi"
echo windows > "$ESP/EFI/Microsoft/Boot/bootmgfw.efi"
mkdir -p /boot/grub/fonts
cp "$W/vmlinuz" /boot/vmlinuz-linux-choutes; cp "$W/initramfs.img" /boot/initramfs-linux-choutes.img
cp "$W/unicode.pf2" /boot/grub/fonts/
cat > /boot/grub/grub.cfg <<'CFG'
insmod part_gpt
insmod fat
insmod all_video
insmod gfxterm
if loadfont unicode ; then echo "CHOUTES-GRUB: font loaded"; fi
set timeout=0
serial --unit=0 --speed=115200
terminal_output console serial
terminal_input console serial
echo "CHOUTES-GRUB: started from the Secure Boot setup"
menuentry "ChoutesOS" {
  linux /boot/vmlinuz-linux-choutes console=ttyS0 panic=-1 loglevel=7
  initrd /boot/initramfs-linux-choutes.img
}
CFG
stub() { printf '#!/usr/bin/bash\necho "%s $*" >> %s/calls\n%s\n' "$1" "$S" "$2" > "$S/bin/$1"; chmod +x "$S/bin/$1"; }
stub bootctl 'echo /espdisk'
stub findmnt 'case "$*" in *FSTYPE*) echo vfat ;; *SOURCE*) echo /dev/vda1 ;; esac'
stub lsblk 'case "$*" in *PKNAME*) echo vda ;; *PARTN*) echo 1 ;; esac'
stub grub-probe 'case "$*" in *abstraction*) echo "" ;; *fs_uuid*) echo 1234-ABCD ;; esac'
stub grub-mkrelpath 'echo /boot/grub'
stub pgrep 'exit 1'
# efibootmgr: the boot entries in a file, as the firmware keeps them (number|label|loader), printed
# like efibootmgr 18. At first: the installer's entry "Choutes Project" for its GRUB, and Windows.
cat > "$S/bin/efibootmgr" <<'EFI'
#!/usr/bin/bash
echo "efibootmgr $*" >> "$STUB/calls"
nv="$STUB/nvram"; ord="$STUB/order"; num=""; label=""; loader=""; act=list
while (( $# )); do
  case "$1" in
    -b|--bootnum) num="${2^^}"; shift ;;
    -B|--delete-bootnum) act=delete ;;
    -c|--create) act=create ;;
    -L|--label) label="$2"; shift ;;
    -l|--loader) loader="$2"; shift ;;
    -o|--bootorder) act=order; o="$2"; shift ;;
    -n|--bootnext) act=next; o="$2"; shift ;;
    -N|--delete-bootnext) act=nonext ;;
    -d|--disk|-p|--part) shift ;;
  esac; shift
done
case "$act" in
  delete) grep -q "^$num|" "$nv" || exit 1; sed -i "/^$num|/d" "$nv"
          echo "$(tr ',' '\n' < "$ord" | grep -v "^$num$" | paste -sd,)" > "$ord" ;;
  create) if [[ -z "$num" ]]; then for i in $(seq 0 99); do n=$(printf %04X $i); grep -q "^$n|" "$nv" || { num=$n; break; }; done; fi
          grep -q "^$num|" "$nv" && exit 1
          echo "$num|$label|$loader" >> "$nv"; o="$(cat "$ord")"; echo "$num${o:+,$o}" > "$ord" ;;
  order) echo "$o" > "$ord" ;;
  next) grep -q "^${o^^}|" "$nv" || exit 1; echo "${o^^}" > "$STUB/next" ;;
  nonext) rm -f "$STUB/next" ;;
  list) [[ -s "$STUB/current" ]] && echo "BootCurrent: $(cat "$STUB/current")"
        [[ -s "$STUB/next" ]] && echo "BootNext: $(cat "$STUB/next")"
        echo "BootOrder: $(cat "$ord")"
        while IFS='|' read -r n l p; do
          if [[ -n "$p" ]]; then printf 'Boot%s* %s\tHD(1,GPT,0b1c,0x800,0x100000)/%s\n' "$n" "$l" "$p"
          else printf 'Boot%s* %s\tVenHw(cafe)\n' "$n" "$l"; fi
        done < "$nv" ;;
esac
exit 0
EFI
chmod +x "$S/bin/efibootmgr"; export STUB="$S"
printf '0000|UEFI Misc|\n0001|Choutes Project|\\EFI\\Choutes-Project\\grubx64.efi\n0004|Windows Boot Manager|\\EFI\\Microsoft\\Boot\\bootmgfw.efi\n' > "$S/nvram"
echo "0001,0004,0000" > "$S/order"
entry() { grep -i "^$1|" "$S/nvram"; }   # number: its line
is_shim_f() { cmp -s "$1" "$W/shim/shimx64.efi"; }
stub mokutil 'case "$*" in --generate-hash=*) echo "\$6\$fake\$hash" ;; --list-new) [ -e '"$S"'/imported ] && openssl x509 -inform DER -in /var/lib/choutes-secureboot/mok/MOK.der -noout -fingerprint -sha1 | sed "s/.*=/SHA1 Fingerprint: /" ;; --import*) touch '"$S"'/imported ;; esac; exit 0'
export PATH="$S/bin:$PATH" CHOUTES_SB_SYSEFI="$S/sysefi" CHOUTES_SB_SHIMDIR="$W/shim" CHOUTES_SB_BOOTID=boot-1
mkdir -p /usr/share/choutes-kernel  # (no DKMS file here)
# A key made earlier by choutes-secureboot mok-setup, with the module-signing usage that shim refuses.
install -d -m 700 /var/lib/choutes-secureboot/mok
( cd /var/lib/choutes-secureboot/mok && openssl req -new -x509 -newkey rsa:2048 -sha256 -days 2 -nodes -subj "/CN=old/" \
    -addext "extendedKeyUsage=codeSigning,1.3.6.1.4.1.2312.16.1.2" -keyout MOK.priv -outform DER -out MOK.der 2>/dev/null )
out="$(/usr/lib/choutes/secure-boot prepare 2>"$W/helper-prepare.err")"; rc=$?
echo "$out"; cat "$W/helper-prepare.err"
(( rc == 0 )) && grep -q '^prepared=yes' <<< "$out" && pass "prepare ends with prepared=yes" || fail "prepare failed (rc $rc)"
grep -qx 'enroll=requested' <<< "$out" && ! grep -q '^code=' <<< "$out" && pass "prepare asks for the enrollment and prints no code" || fail "enroll line"
grep -qx 'mokutil --generate-hash=choutesproject' "$S/calls" && ! grep -q 'generate-hash=[0-9]' "$S/calls" \
  && pass "the enrollment takes the fixed password choutesproject" || fail "the enrollment password is not choutesproject"
M=/var/lib/choutes-secureboot/mok
! openssl x509 -inform DER -in $M/MOK.der -noout -text | grep -q 2312.16.1.2 && ls -d /var/lib/choutes-secureboot/mok.modsign-* >/dev/null 2>&1 \
  && pass "an earlier module-signing key is kept aside and a code-signing key is made" || fail "the earlier key was used"
[[ "$(stat -c %a $M/MOK.priv)" == 600 && "$(stat -c %a $M)" == 700 ]] && pass "the private key is root-only" || fail "private key permissions"
sbverify --cert $M/MOK.pem "$ESP/EFI/ChoutesOS/grubx64.efi" >/dev/null 2>&1 && pass "GRUB on the EFI partition is signed with the key" || fail "GRUB not signed"
cmp -s "$ESP/EFI/ChoutesOS/shimx64.efi" "$W/shim/shimx64.efi" && pass "shim is the file signed by Microsoft, unchanged" || fail "shim differs"
sbverify --cert $M/MOK.pem /boot/vmlinuz-linux-choutes >/dev/null 2>&1 && pass "the kernel in /boot is signed" || fail "kernel not signed"
cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/shim/shimx64.efi" && cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI.choutes-backup" "$W/old-bootx64.efi" \
  && pass "the fallback GRUB is now shim, the old file is kept as a backup" || fail "fallback"
grep -q -- "efibootmgr --create --disk /dev/vda --part 1 --label ChoutesOS --loader \\\\EFI\\\\ChoutesOS\\\\shimx64.efi" "$S/calls" \
  && pass "a boot entry for shim is made" || fail "no boot entry"
[[ -z "$(entry 0001)" ]] && ! grep -qi 'Choutes Project\|Choutes-Project' "$S/nvram" && grep -q '^REMOVED_ENTRIES=0001|Choutes Project|Choutes-Project$' /var/lib/choutes-secureboot/choutes-setup \
  && pass "the installer's entry Choutes Project is removed (one ChoutesOS in the boot menu; MSI went back to it)" || fail "installer entry: $(cat "$S/nvram" | tr '\n' ' ')"
[[ "$(cat "$S/next" 2>/dev/null)" == 0002 ]] && pass "the next restart starts shim once (BootNext), whatever order the firmware keeps" || fail "BootNext: $(cat "$S/next" 2>/dev/null)"
[[ "$(entry 0004)" == '0004|Windows Boot Manager|\EFI\Microsoft\Boot\bootmgfw.efi' ]] && pass "the Windows entry stays" || fail "Windows entry"
[[ "$(cat "$S/order")" == 0002,0004,0000 ]] && pass "boot order: ChoutesOS (shim), then the rest as before" || fail "boot order $(cat "$S/order")"
D="$ESP/EFI/Choutes-Project"; K=/var/lib/choutes-secureboot/installer/Choutes-Project
[[ ! -e "$D" ]] && cmp -s "$K/grubx64.efi.choutes-backup" "$W/old-installer-grub.efi" \
  && pass "the installer's folder EFI/Choutes-Project is removed; its GRUB is kept for undo" || fail "installer folder: $(ls "$ESP/EFI" | tr '\n' ' ')"
cmp -s "$ESP/EFI/choutes-other/grubx64.efi" "$W/other-grub.efi" && [[ ! -e "$ESP/EFI/choutes-other/shimx64.efi" ]] \
  && pass "another system's GRUB is left as it is" || fail "another system's GRUB changed"
grep -q '^BOOTFIX=boot-1$' /var/lib/choutes-secureboot/choutes-setup && pass "the start of the request is recorded" || fail "BOOTFIX"
grep -q -- "mokutil --import /var/lib/choutes-secureboot/mok/MOK.der --hash-file" "$S/calls" && pass "shim is asked to enroll the key" || fail "no mokutil --import"
grep -q '^MODE=shim' /etc/choutes-secureboot.conf && pass "choutes-secureboot signs with the same key after kernel updates" || fail "conf"
st="$(/usr/lib/choutes/secure-boot status)"; echo "$st"
grep -q '^prepared=yes' <<< "$st" && grep -q '^key=pending' <<< "$st" && pass "status: prepared, key waits for the restart" || fail "status"
grep -qx 'enroll_password=fixed' <<< "$st" && pass "status: the waiting request takes the ChoutesOS password" || fail "status enroll_password"
grep -qx 'skipped=no' <<< "$st" && pass "status: before the restart nothing was skipped" || fail "status skipped before restart"
CHOUTES_SB_BOOTID=boot-2 /usr/lib/choutes/secure-boot status | grep -qx 'skipped=yes' \
  && pass "status: restarted and the key still waits, so the firmware skipped shim (Software shows Fix Startup)" || fail "status skipped after restart"
/usr/lib/choutes/secure-boot ready && pass "ready says yes" || fail "ready"
# A new kernel after an update is signed by the pacman hook.
cp "$W/vmlinuz" /boot/vmlinuz-linux-lts
/usr/lib/choutes/secure-boot refresh 2>&1 | tail -3
sbverify --cert $M/MOK.pem /boot/vmlinuz-linux-lts >/dev/null 2>&1 && pass "refresh signs a new kernel" || fail "refresh"
# A request from before 5.5.4 (one-time code, no ENROLL_PASSWORD) is asked again with the password.
sed -i '/^ENROLL_PASSWORD=/d' /var/lib/choutes-secureboot/choutes-setup; : > "$S/calls"
/usr/lib/choutes/secure-boot refresh 2>&1 | tail -2
grep -qx 'mokutil --generate-hash=choutesproject' "$S/calls" && grep -q '^ENROLL_PASSWORD=fixed$' /var/lib/choutes-secureboot/choutes-setup \
  && pass "refresh asks again with the password when an old one-time code waits" || fail "old request not asked again"
: > "$S/calls"; /usr/lib/choutes/secure-boot refresh >/dev/null 2>&1
! grep -q 'generate-hash' "$S/calls" && pass "refresh leaves a request with the password as it is" || fail "refresh asked again needlessly"
# A second prepare keeps the key and the old boot order.
fp1="$(openssl x509 -inform DER -in $M/MOK.der -noout -fingerprint -sha1)"
/usr/lib/choutes/secure-boot prepare >/dev/null 2>&1
[[ "$(openssl x509 -inform DER -in $M/MOK.der -noout -fingerprint -sha1)" == "$fp1" ]] && grep -q '^OLD_BOOTORDER=0001,0004,0000$' /var/lib/choutes-secureboot/choutes-setup \
  && pass "a second prepare keeps the key and the first boot order" || fail "second prepare"
# The disk for QEMU: the EFI partition and /boot on one FAT disk with the UUID GRUB searches for.
mkdir -p "$W/helper-esp/boot"; cp -r "$ESP/EFI" "$W/helper-esp/"; cp -r /boot/grub /boot/vmlinuz-linux-choutes /boot/initramfs-linux-choutes.img "$W/helper-esp/boot/"
cp $M/MOK.pem "$W/helper-mok.pem"
/usr/lib/choutes/secure-boot undo 2>&1 | tail -1
cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/old-bootx64.efi" && [[ ! -d "$ESP/EFI/ChoutesOS" ]] && pass "undo puts the old files back" || fail "undo"
cmp -s "$ESP/EFI/Choutes-Project/grubx64.efi" "$W/old-installer-grub.efi" && [[ ! -e "$ESP/EFI/Choutes-Project/shimx64.efi" ]] \
  && [[ "$(entry 0001)" == '0001|Choutes Project|\EFI\Choutes-Project\grubx64.efi' ]] && [[ -z "$(entry 0002)" ]] \
  && [[ "$(cat "$S/order")" == 0001,0004,0000 ]] && [[ ! -e "$S/next" ]] && [[ ! -e "$K" ]] \
  && pass "undo: the installer's GRUB and entry are back, the setup's entry is gone, the boot order is the old one" || fail "undo installer: $(cat "$S/nvram" "$S/order" | tr '\n' ' ')"

# A computer set up with Software 5.5.5 or earlier (only EFI/ChoutesOS and its own entry): the
# update's pacman hook (refresh) makes the installer's entry start shim too.
if [[ -f "$W/old-secure-boot" ]]; then
  cp "$W/old-installer-grub.efi" "$ESP/EFI/Choutes-Project/grubx64.efi"
  printf '0000|UEFI Misc|\n0001|Choutes Project|\\EFI\\Choutes-Project\\grubx64.efi\n0004|Windows Boot Manager|\\EFI\\Microsoft\\Boot\\bootmgfw.efi\n' > "$S/nvram"
  echo "0001,0004,0000" > "$S/order"
  install -m755 "$W/old-secure-boot" /usr/lib/choutes/secure-boot
  /usr/lib/choutes/secure-boot prepare >/dev/null 2>&1
  [[ "$(entry 0001)" == *'Choutes-Project\grubx64.efi' ]] && pass "(5.5.5 leaves the installer's entry starting GRUB directly: the bug)" || fail "old helper state"
  # The firmware (MSI) put its own order back: the installer's entry first.
  echo "0001,0002,0004,0000" > "$S/order"
  install -m755 "$W/choutes-secure-boot" /usr/lib/choutes/secure-boot
  CHOUTES_SB_BOOTID=boot-2 /usr/lib/choutes/secure-boot refresh 2>&1 | tail -3
  [[ -z "$(entry 0001)" && ! -e "$ESP/EFI/Choutes-Project" ]] && cmp -s "$K/grubx64.efi.choutes-backup" "$W/old-installer-grub.efi" \
    && pass "refresh after the update: the installer's entry and folder (Choutes Project) are removed" || fail "refresh did not remove the installer entry: $(cat "$S/nvram" | tr '\n' ' ')"
  [[ "$(cat "$S/order")" == 0002,0004,0000 ]] && pass "refresh: ChoutesOS first again" || fail "refresh order $(cat "$S/order")"
  : > "$S/calls"; /usr/lib/choutes/secure-boot refresh >/dev/null 2>&1
  ! grep -q -- '--bootorder\|--create\|--delete' "$S/calls" && pass "a later refresh changes no boot entry" || fail "refresh changes entries every time"
  /usr/lib/choutes/secure-boot undo >/dev/null 2>&1
fi

# The real MSI case (Wafiq's PC, 5.5.6): the installer's GRUB has no /boot UUID that grub-probe
# gives, but the firmware started it this time (BootCurrent): it is this system's GRUB.
rm -rf "$ESP/EFI/ChoutesOS" "$ESP/EFI/BOOT"; mkdir -p "$ESP/EFI/BOOT" "$ESP/EFI/Choutes-Project"; rm -f "$ESP/EFI/Choutes-Project/"*
printf 'search.fs_uuid 9999-FFFF root\nset prefix=($root)/@/boot/grub\n' > /tmp/load2.cfg
grub-mkimage -O x86_64-efi -c /tmp/load2.cfg -p /@/boot/grub -o "$ESP/EFI/Choutes-Project/grubx64.efi" part_gpt btrfs search_fs_uuid
cp "$ESP/EFI/Choutes-Project/grubx64.efi" "$ESP/EFI/BOOT/BOOTX64.EFI"; cp "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/msi-grub.efi"
printf '%s\n' '0004|Choutes Project|\EFI\CHOUTES-PROJECT\GRUBX64.EFI' '0005|UEFI OS|\EFI\BOOT\BOOTX64.EFI' > "$S/nvram"; echo "0004,0005" > "$S/order"; echo 0004 > "$S/current"
rm -f "$S/next"; out="$(/usr/lib/choutes/secure-boot prepare 2>&1)"
D="$ESP/EFI/Choutes-Project"
[[ -z "$(entry 0004)" && ! -e "$D" ]] && cmp -s "$K/grubx64.efi.choutes-backup" "$W/msi-grub.efi" && [[ "$(cat "$S/order")" == 0000,0005 ]] \
  && pass "MSI: the GRUB the firmware started (BootCurrent) is ChoutesOS's; its entry 0004 and folder are removed, ChoutesOS first" || fail "MSI case: $(cat "$S/nvram" "$S/order" | tr '\n' ' ') $out"
cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/shim/shimx64.efi" && cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI.choutes-backup" "$W/msi-grub.efi" \
  && pass "MSI: the fallback copy of the installer's GRUB (UEFI OS) is shim too" || fail "MSI fallback"
[[ -n "$(cat "$S/next" 2>/dev/null)" ]] && [[ "$(entry "$(cat "$S/next")")" == *'ChoutesOS\shimx64.efi' ]] && pass "MSI: BootNext is the ChoutesOS shim entry" || fail "MSI BootNext"
/usr/lib/choutes/secure-boot undo >/dev/null 2>&1
cmp -s "$D/grubx64.efi" "$W/msi-grub.efi" && cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/msi-grub.efi" && [[ ! -e "$D/shimx64.efi" ]] \
  && [[ "$(entry 0004)" == '0004|Choutes Project|\EFI\Choutes-Project\grubx64.efi' && "$(cat "$S/order")" == 0004,0005 ]] \
  && pass "MSI: undo puts the installer's GRUB back" || fail "MSI undo"
# The same PC set up with Software 5.5.6 (it left the installer's GRUB and entry as they were):
# the update's pacman hook (refresh) makes them start shim and asks for BootNext again.
if [[ -f "$W/old556-secure-boot" ]]; then
  printf '%s\n' '0004|Choutes Project|\EFI\CHOUTES-PROJECT\GRUBX64.EFI' '0005|UEFI OS|\EFI\BOOT\BOOTX64.EFI' > "$S/nvram"; echo "0004,0005" > "$S/order"; echo 0004 > "$S/current"
  install -m755 "$W/old556-secure-boot" /usr/lib/choutes/secure-boot
  /usr/lib/choutes/secure-boot prepare >/dev/null 2>&1
  cmp -s "$D/grubx64.efi" "$W/msi-grub.efi" && [[ ! -e "$D/shimx64.efi" ]] && pass "(5.5.6 leaves the MSI installer's GRUB as it is: the bug)" || fail "5.5.6 state"
  echo "0004,0005,0000" > "$S/order"; rm -f "$S/next"   # MSI put its own entries first again
  install -m755 "$W/choutes-secure-boot" /usr/lib/choutes/secure-boot
  CHOUTES_SB_BOOTID=boot-3 /usr/lib/choutes/secure-boot refresh >/dev/null 2>&1
  [[ -z "$(entry 0004)" && ! -e "$D" ]] && ! grep -qi choutes.project "$S/nvram" \
    && cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/shim/shimx64.efi" && grep -qx FALLBACK=yes /var/lib/choutes-secureboot/choutes-setup 2>/dev/null \
    && pass "refresh after 5.5.6 (MSI): the installer's entry and folder are removed, the fallback file starts shim" || fail "refresh 5.5.6 MSI: $(cat "$S/nvram" | tr '\n' ' ')"
  [[ "$(entry "$(cat "$S/next" 2>/dev/null)")" == *'shimx64.efi' ]] && pass "refresh after 5.5.6: BootNext set while the key waits" || fail "refresh BootNext"
  /usr/lib/choutes/secure-boot undo >/dev/null 2>&1
  cmp -s "$D/grubx64.efi" "$W/msi-grub.efi" && cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/msi-grub.efi" && pass "undo after refresh: the installer's GRUB is back" || fail "undo after 5.5.6 refresh"
fi
rm -f "$S/current" "$S/next"
cp "$W/old-installer-grub.efi" "$ESP/EFI/Choutes-Project/grubx64.efi"; cp "$W/old-bootx64.efi" "$ESP/EFI/BOOT/BOOTX64.EFI"

# An older installer that used EFI/ChoutesOS itself, with its entry "ChoutesOS" for GRUB.
rm -rf "$ESP/EFI/Choutes-Project" "$ESP/EFI/ChoutesOS"; mkdir -p "$ESP/EFI/ChoutesOS"
cp "$W/old-installer-grub.efi" "$ESP/EFI/ChoutesOS/grubx64.efi"
printf '0000|UEFI Misc|\n0003|ChoutesOS|\\EFI\\ChoutesOS\\grubx64.efi\n' > "$S/nvram"; echo "0003,0000" > "$S/order"
: > "$S/calls"; out="$(/usr/lib/choutes/secure-boot prepare 2>&1)"
[[ "$(entry 0003)" == '0003|ChoutesOS|\EFI\ChoutesOS\shimx64.efi' && "$(wc -l < "$S/nvram")" == 2 ]] \
  && cmp -s "$ESP/EFI/ChoutesOS/grubx64.efi.choutes-backup" "$W/old-installer-grub.efi" \
  && pass "older installer (EFI/ChoutesOS): its entry starts shim, no second entry, its GRUB kept" || fail "older installer: $(cat "$S/nvram" | tr '\n' ' ') $out"
/usr/lib/choutes/secure-boot undo >/dev/null 2>&1
cmp -s "$ESP/EFI/ChoutesOS/grubx64.efi" "$W/old-installer-grub.efi" && [[ ! -e "$ESP/EFI/ChoutesOS/shimx64.efi" ]] \
  && [[ "$(entry 0003)" == '0003|ChoutesOS|\EFI\ChoutesOS\grubx64.efi' ]] \
  && pass "undo (older installer): its GRUB and entry are back, the folder stays" || fail "undo older installer: $(cat "$S/nvram" | tr '\n' ' ')"

# Firmware with no fallback file: the setup makes one (shim), and undo takes it away again.
rm -rf "$ESP/EFI/BOOT" "$ESP/EFI/ChoutesOS"; mkdir -p "$ESP/EFI/Choutes-Project"; cp "$W/old-installer-grub.efi" "$ESP/EFI/Choutes-Project/grubx64.efi"
printf '0001|Choutes Project|\\EFI\\Choutes-Project\\grubx64.efi\n' > "$S/nvram"; echo "0001" > "$S/order"
/usr/lib/choutes/secure-boot prepare >/dev/null 2>&1
cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/shim/shimx64.efi" && [[ -f "$ESP/EFI/BOOT/grubx64.efi" && -f "$ESP/EFI/BOOT/mmx64.efi" ]] \
  && pass "no fallback file: shim is put there" || fail "no fallback made"
/usr/lib/choutes/secure-boot undo >/dev/null 2>&1
[[ ! -e "$ESP/EFI/BOOT/BOOTX64.EFI" ]] && pass "undo removes the fallback file it made" || fail "undo left the made fallback"
chmod -R a+rwX "$W"
