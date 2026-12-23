#!/bin/bash
# Runs the login script of choutes-settings for a user whose automounter was off and unloaded,
# then again after the user switched it off in Settings, which must stay off.
set -u
src=$1; fail=0
pacman -Sy --noconfirm --needed kconfig udisks2 ntfs-3g >/dev/null 2>&1
echo "udisks2 files in /etc: $(pacman -Qlq udisks2 | grep '^/etc/udisks2/' | tr '\n' ' ')"
pacman -Qlq udisks2 | grep -qx /etc/udisks2/mount_options.conf && { echo "mount_options.conf belongs to udisks2"; fail=1; }
echo "ntfs-3g mount helper: $(pacman -Qlq ntfs-3g | grep 'mount\.ntfs' | tr '\n' ' ')"
export HOME=$(mktemp -d) XDG_STATE_HOME= ; mkdir -p "$HOME/.config"
printf '[Module-device_automounter]\nautoload=false\n' > "$HOME/.config/kded5rc"
sh -c ". '$src/packages/choutes-settings/choutes-automount.sh'"
r() { kreadconfig6 --file "$1" --group "$2" --key "$3"; }
for k in AutomountEnabled AutomountOnLogin AutomountOnPlugin AutomountUnknownDevices; do
  v=$(r kded_device_automounterrc General $k); echo "$k=$v"; [ "$v" = true ] || fail=1
done
v=$(r kded5rc Module-device_automounter autoload); echo "autoload=${v:-(default: on)}"; [ -z "$v" ] || fail=1
kwriteconfig6 --file kded_device_automounterrc --group General --key AutomountEnabled --delete
sh -c ". '$src/packages/choutes-settings/choutes-automount.sh'"
v=$(r kded_device_automounterrc General AutomountEnabled); echo "after the user switched it off: AutomountEnabled=${v:-(default: off)}"; [ -z "$v" ] || fail=1
[ $fail = 0 ] && echo "RESULT: passed" || echo "RESULT: FAILED"
exit $fail
