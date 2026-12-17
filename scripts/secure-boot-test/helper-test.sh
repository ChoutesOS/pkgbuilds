#!/usr/bin/bash
# Runs /usr/lib/choutes/secure-boot (choutes-secure-boot) in an Arch Linux container as on a
# ChoutesOS computer: the firmware commands (efibootmgr, mokutil, bootctl) are stand-ins that
# record what they were asked; GRUB, sbsign and openssl are the real ones. The EFI partition and
# /boot it makes are then started in QEMU with Secure Boot on (shim-chain-test.sh, case helper).
#   helper-test.sh WORKDIR   (WORKDIR has shim/, vmlinuz, initramfs.img, unicode.pf2)
set -uo pipefail
W="$1"; R="$W/helper-results.txt"; : > "$R"
pass() { echo "PASS  $*" | tee -a "$R"; }; fail() { echo "FAIL  $*" | tee -a "$R"; }
pacman -Sy --noconfirm --needed grub sbsigntools openssl diffutils >/dev/null 2>&1 || { echo "pacman failed"; exit 1; }
install -Dm755 "$W/choutes-grub-image" /usr/lib/choutes/grub-image
install -Dm755 "$W/choutes-secure-boot" /usr/lib/choutes/secure-boot
S=/w-stub; mkdir -p "$S/bin" "$S/sysefi/efivars"; echo 64 > "$S/sysefi/fw_platform_size"; : > "$S/calls"
ESP=/espdisk; mkdir -p "$ESP/EFI/BOOT"
# The installer's fallback file: an ordinary GRUB, as installEFIFallback leaves it.
grub-mkimage -O x86_64-efi -p /boot/grub -o "$ESP/EFI/BOOT/BOOTX64.EFI" normal part_gpt fat
cp "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/old-bootx64.efi"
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
# efibootmgr: no entry at first; after --create, one entry for \EFI\ChoutesOS\shimx64.efi.
stub efibootmgr 'f='"$S"'/entry; case "$*" in *--create*) touch $f ;; esac
echo "BootOrder: 0001,0000"; echo "Boot0000* UEFI Misc"; echo "Boot0001* Choutes-Project	HD(1,GPT)/File(\\EFI\\Choutes-Project\\grubx64.efi)"
[ -e $f ] && echo "Boot0003* ChoutesOS	HD(1,GPT)/File(\\EFI\\ChoutesOS\\shimx64.efi)"; exit 0'
stub mokutil 'case "$*" in --generate-hash=*) echo "\$6\$fake\$hash" ;; --list-new) [ -e '"$S"'/imported ] && openssl x509 -inform DER -in /var/lib/choutes-secureboot/mok/MOK.der -noout -fingerprint -sha1 | sed "s/.*=/SHA1 Fingerprint: /" ;; --import*) touch '"$S"'/imported ;; esac; exit 0'
export PATH="$S/bin:$PATH" CHOUTES_SB_SYSEFI="$S/sysefi" CHOUTES_SB_SHIMDIR="$W/shim"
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
grep -q -- "efibootmgr --bootorder 0003,0001,0000" "$S/calls" && pass "shim's entry is first, the old entries stay" || fail "boot order"
grep -q -- "mokutil --import /var/lib/choutes-secureboot/mok/MOK.der --hash-file" "$S/calls" && pass "shim is asked to enroll the key" || fail "no mokutil --import"
grep -q '^MODE=shim' /etc/choutes-secureboot.conf && pass "choutes-secureboot signs with the same key after kernel updates" || fail "conf"
st="$(/usr/lib/choutes/secure-boot status)"; echo "$st"
grep -q '^prepared=yes' <<< "$st" && grep -q '^key=pending' <<< "$st" && pass "status: prepared, key waits for the restart" || fail "status"
grep -qx 'enroll_password=fixed' <<< "$st" && pass "status: the waiting request takes the ChoutesOS password" || fail "status enroll_password"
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
[[ "$(openssl x509 -inform DER -in $M/MOK.der -noout -fingerprint -sha1)" == "$fp1" ]] && grep -q '^OLD_BOOTORDER=0001,0000$' /var/lib/choutes-secureboot/choutes-setup \
  && pass "a second prepare keeps the key and the first boot order" || fail "second prepare"
# The disk for QEMU: the EFI partition and /boot on one FAT disk with the UUID GRUB searches for.
mkdir -p "$W/helper-esp/boot"; cp -r "$ESP/EFI" "$W/helper-esp/"; cp -r /boot/grub /boot/vmlinuz-linux-choutes /boot/initramfs-linux-choutes.img "$W/helper-esp/boot/"
cp $M/MOK.pem "$W/helper-mok.pem"
/usr/lib/choutes/secure-boot undo 2>&1 | tail -1
cmp -s "$ESP/EFI/BOOT/BOOTX64.EFI" "$W/old-bootx64.efi" && [[ ! -d "$ESP/EFI/ChoutesOS" ]] && pass "undo puts the old files back" || fail "undo"
chmod -R a+rwX "$W"
