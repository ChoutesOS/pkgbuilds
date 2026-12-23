#!/bin/bash
# Mounts NTFS, exFAT and FAT drive images through udisks as an ordinary user, as Dolphin and
# the automounter of KDE Plasma do, and checks that the user can add and delete files.
set -u
src=$1; user=runner; fail=0
conf=$src/packages/choutes-settings/choutes-udisks-mount-options.conf
apt-get -qq update >/dev/null && apt-get -qq install -y udisks2 ntfs-3g exfatprogs dosfstools attr >/dev/null
modprobe ntfs3 2>/dev/null || true
cat > /etc/polkit-1/rules.d/50-usb-test.rules <<R
polkit.addRule(function(a, s) { if (s.user == "$user" && a.id.indexOf("org.freedesktop.udisks2.") == 0) return polkit.Result.YES; });
R
systemctl restart polkit udisks2; sleep 2
as() { sudo -u "$user" "$@"; }
work=$(mktemp -d); chmod 755 "$work"

# An NTFS drive as Windows leaves it: a folder and a file with the read-only mark.
truncate -s 64M "$work/ntfs.img"; mkntfs -q -F -Q -L "USB Drive" "$work/ntfs.img"
mkdir "$work/m"; ntfs-3g "$work/ntfs.img" "$work/m"
mkdir "$work/m/Photos"; echo a > "$work/m/Photos/a.txt"; echo b > "$work/m/b.txt"
setfattr -n system.ntfs_attrib_be -v 0x00000011 "$work/m/Photos"
setfattr -n system.ntfs_attrib_be -v 0x00000021 "$work/m/b.txt"
umount "$work/m"
truncate -s 64M "$work/exfat.img"; mkfs.exfat -q -L USB "$work/exfat.img" >/dev/null
truncate -s 64M "$work/fat.img"; mkfs.vfat -n USB "$work/fat.img" >/dev/null
chmod 666 "$work"/*.img

try() { # image label
  local dev mp
  dev=$(as udisksctl loop-setup --no-user-interaction -f "$1" | grep -o '/dev/loop[0-9]*')
  sleep 1
  mp=$(as udisksctl mount --no-user-interaction -b "$dev" | sed -n 's/^Mounted .* at //p')
  echo "-- $2: $(findmnt -no FSTYPE,OPTIONS "$mp")"
  echo "   owner: $(stat -c '%U %A' "$mp")"
  [ -d "$mp/Photos" ] && echo "   Photos: $(stat -c '%U %A' "$mp/Photos")"
  local ok=1
  as sh -c "echo new > '$mp/new.txt' && rm '$mp/new.txt'" || ok=0
  if [ -d "$mp/Photos" ]; then
    as sh -c "rm '$mp/Photos/a.txt' && echo c > '$mp/Photos/c.txt' && rm '$mp/b.txt' && mkdir '$mp/Folder' && rmdir '$mp/Folder'" || ok=0
  fi
  echo "   add and delete files as the user: $([ $ok = 1 ] && echo yes || echo NO)"
  as udisksctl unmount --no-user-interaction -b "$dev" >/dev/null
  as udisksctl loop-delete --no-user-interaction -b "$dev"
  return $((1 - ok))
}

echo "== Built-in udisks options (before):"
cp "$work/ntfs.img" "$work/ntfs-before.img"; chmod 666 "$work/ntfs-before.img"; try "$work/ntfs-before.img" NTFS || true
echo "== ChoutesOS options (/etc/udisks2/mount_options.conf):"
install -Dm644 "$conf" /etc/udisks2/mount_options.conf; systemctl restart udisks2; sleep 2
try "$work/ntfs.img" NTFS || fail=1
try "$work/exfat.img" exFAT || fail=1
try "$work/fat.img" FAT || fail=1
[ $fail = 0 ] && echo "RESULT: all drives belong to the user" || echo "RESULT: FAILED"
exit $fail
