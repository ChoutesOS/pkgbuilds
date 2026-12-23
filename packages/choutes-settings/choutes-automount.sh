# ChoutesOS: USB sticks, external disks and memory cards are mounted by themselves when they
# are plugged in, and at login. Before Plasma starts, once for every user, the automounter of
# KDE Plasma is switched on and allowed to load again (it stops its own loading while it is
# switched off). A user who switches it off again in Settings > Removable Storage keeps that.
_choutes_am="${XDG_STATE_HOME:-$HOME/.local/state}/choutes/automount-1"
if [ ! -e "$_choutes_am" ] && command -v kwriteconfig6 >/dev/null 2>&1; then
  for _choutes_key in AutomountEnabled AutomountOnLogin AutomountOnPlugin AutomountUnknownDevices; do
    kwriteconfig6 --file kded_device_automounterrc --group General --key "$_choutes_key" --type bool true
  done
  kwriteconfig6 --file kded5rc --group Module-device_automounter --key autoload --delete
  mkdir -p "${_choutes_am%/*}" && : > "$_choutes_am"
fi
unset _choutes_am _choutes_key
true
