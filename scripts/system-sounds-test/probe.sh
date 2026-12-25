#!/bin/bash
# Probe: what happens to the system sounds when the "Notification sounds" stream was once
# moved to another output (for example HDMI), and how that saved output can be cleared.
set -u
fix=$1
pipewire >/tmp/pw.log 2>&1 & sleep 1
wireplumber >/tmp/wp.log 2>&1 & sleep 1
pipewire-pulse >/tmp/pp.log 2>&1 & sleep 2
pactl load-module module-null-sink sink_name=out >/dev/null
pactl load-module module-null-sink sink_name=hdmi >/dev/null
pactl set-default-sink out
export HOME=$(mktemp -d); mkdir -p "$HOME/.config"
snd=/usr/share/sounds/choutes/stereo/desktop-login.oga

peak() { # sink command...
  local s=$1; shift
  parecord --device=$s.monitor --file-format=wav /tmp/$s.wav & local r=$!
  sleep 0.5; timeout 15 "$@" >/dev/null 2>&1; sleep 0.5; kill $r; wait $r 2>/dev/null
  python3 /usr/share/choutes-test/peak.py /tmp/$s.wav 2>/dev/null || echo 0
}
where() { # label command...
  local l=$1; shift
  parecord --device=hdmi.monitor --file-format=wav /tmp/h.wav & local r2=$!
  local o; o=$(peak out "$@"); kill $r2; wait $r2 2>/dev/null
  local h; h=$(python3 /usr/share/choutes-test/peak.py /tmp/h.wav 2>/dev/null || echo 0)
  printf '   %-36s out %6s  hdmi %6s\n' "$l" "$o" "$h"
}
dump() {
  python3 - <<'PY'
import importlib.machinery, importlib.util, ctypes
l = importlib.machinery.SourceFileLoader('fix', '/src/packages/choutes-plasma-theme/choutes-sounds-fix')
s = importlib.util.spec_from_loader('fix', l); f = importlib.util.module_from_spec(s); l.exec_module(f)
p = f.Pulse(); p.wait_ready(); out = []
def got(_c, info, eol, _u):
    if eol == 0 and info:
        i = info.contents
        out.append((i.name, i.device, i.mute, list(i.volume.values[:i.volume.channels])))
cb = f.READ_CB(got); p.run(p.pa.pa_ext_stream_restore_read(p.ctx, cb, None))
for e in out: print('   entry', e)
PY
  for x in "$HOME"/.local/state/wireplumber/*; do [ -f "$x" ] && { echo "   -- $x"; sed 's/^/      /' "$x"; }; done
  pw-metadata -n route-settings 2>/dev/null | sed 's/^/   meta /'
}
all() {
  where "paplay (no role, like music)" paplay $snd
  where "paplay media.role=event" paplay --property=media.role=event $snd
  where "start of session sound" /usr/lib/plasma-startup-sound
  where "exitkde event" /tmp/ev/event plasma_workspace exitkde
}
/tmp/ev/notifyd & sleep 1

echo "== fresh"; dump; all
echo "== move a playing system sound to hdmi (as a user picking HDMI for it once)"
paplay --property=media.role=event $snd & pp=$!; sleep 0.3
id=$(pactl list sink-inputs short | awk 'NR==1{print $1}'); pactl move-sink-input "$id" hdmi; wait $pp
sleep 1; dump; all
echo "== same for the canberra start sound"
/usr/lib/plasma-startup-sound & pp=$!; sleep 0.3
pactl list sink-inputs | grep -E 'Sink Input|media.role|application.name|Sink:'
id=$(pactl list sink-inputs short | awk 'NR==1{print $1}'); [ -n "$id" ] && pactl move-sink-input "$id" hdmi; wait $pp
sleep 1; dump; all
echo "== after restart of the sound services"
kill %2 %3 2>/dev/null; pkill -x pipewire-pulse; pkill -x wireplumber; sleep 1
wireplumber >>/tmp/wp.log 2>&1 & sleep 1; pipewire-pulse >>/tmp/pp.log 2>&1 & sleep 2
dump; all
for mode in 1 2; do
  echo "== write event entry with no device, mode $mode"
  python3 - "$mode" <<'PY'
import importlib.machinery, importlib.util, ctypes, sys
l = importlib.machinery.SourceFileLoader('fix', '/src/packages/choutes-plasma-theme/choutes-sounds-fix')
s = importlib.util.spec_from_loader('fix', l); f = importlib.util.module_from_spec(s); l.exec_module(f)
p = f.Pulse(); p.wait_ready(); e = p.event_entry(); print('   before', e and e.device)
if e:
    e.device = None
    cb = f.SUCCESS_CB(lambda *_: None)
    p.run(p.pa.pa_ext_stream_restore_write(p.ctx, int(sys.argv[1]), ctypes.byref(e), 1, 1, cb, None))
PY
  sleep 1; dump; all
done
echo "== wireplumber log"; tail -30 /tmp/wp.log
