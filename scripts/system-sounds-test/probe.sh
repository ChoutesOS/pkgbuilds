#!/bin/bash
# Probe: the system sounds (media.role=event) once moved to another output stay there for good,
# while music keeps the default output. Which config makes them follow the default again?
set -u
pacman -Q pipewire wireplumber | sed 's/^/   /'
export HOME=$(mktemp -d); mkdir -p "$HOME/.config"
snd=/usr/share/sounds/choutes/stereo/desktop-login.oga
start() {
  pipewire >>/tmp/pw.log 2>&1 & sleep 1
  wireplumber >>/tmp/wp.log 2>&1 & sleep 1
  pipewire-pulse >>/tmp/pp.log 2>&1 & sleep 2
  pactl load-module module-null-sink sink_name=out >/dev/null
  pactl load-module module-null-sink sink_name=hdmi >/dev/null
  pactl set-default-sink out; sleep 1
}
stop() { pkill -TERM -x pipewire-pulse; pkill -TERM -x wireplumber; sleep 1; pkill -TERM -x pipewire; sleep 1; }
where() { # label command...
  local l=$1; shift
  parecord --device=out.monitor --file-format=wav /tmp/o.wav & local a=$!
  parecord --device=hdmi.monitor --file-format=wav /tmp/h.wav & local b=$!
  sleep 0.5; timeout 15 "$@" >/dev/null 2>&1; sleep 0.5; kill $a $b; wait $a $b 2>/dev/null
  local o h; o=$(python3 /usr/share/choutes-test/peak.py /tmp/o.wav 2>/dev/null || echo 0)
  h=$(python3 /usr/share/choutes-test/peak.py /tmp/h.wav 2>/dev/null || echo 0)
  printf '   %-30s out %6s  hdmi %6s  -> %s\n' "$l" "$o" "$h" "$([ "$o" -gt 300 ] && echo default || { [ "$h" -gt 300 ] && echo HDMI || echo none; })"
}
all() {
  where "music (no role)" paplay $snd
  where "system sound (event)" paplay --property=media.role=event $snd
  where "start of session" /usr/lib/plasma-startup-sound
  where "sign out (exitkde)" /tmp/ev/event plasma_workspace exitkde
}
state() { for x in "$HOME"/.local/state/wireplumber/*; do [ -f "$x" ] && { echo "   -- ${x##*/}"; grep -i -E 'role|target' "$x" | sed 's/^/      /'; }; done; }
reboot() { stop; start; /tmp/ev/notifyd & sleep 1; }

start; /tmp/ev/notifyd & sleep 1
echo "== fresh"; all
echo "== the user moves one system sound to HDMI once"
paplay --property=media.role=event $snd & pp=$!; sleep 0.3
pactl move-sink-input "$(pactl list sink-inputs short | awk 'NR==1{print $1}')" hdmi; wait $pp; sleep 2
all
echo "== after a restart of the computer"; reboot; state; all

echo "== V1: pipewire-pulse rule state.restore-target=false for media.role=event"
mkdir -p /usr/share/pipewire/pipewire-pulse.conf.d
cat > /usr/share/pipewire/pipewire-pulse.conf.d/50-choutes-system-sounds.conf <<'C'
pulse.rules = [
  { matches = [ { media.role = "event" } ]
    actions = { update-props = { state.restore-target = false } } }
]
C
reboot; all
echo "   still remembers volume? (set event stream 40% then restart)"
rm /usr/share/pipewire/pipewire-pulse.conf.d/50-choutes-system-sounds.conf

echo "== V2: wireplumber stream rule state.restore-target=false for media.role=event"
mkdir -p /usr/share/wireplumber/wireplumber.conf.d
cat > /usr/share/wireplumber/wireplumber.conf.d/50-choutes-system-sounds.conf <<'C'
stream.rules = [
  { matches = [ { media.role = "event" } ]
    actions = { update-props = { state.restore-target = false } } }
]
C
reboot; all
rm /usr/share/wireplumber/wireplumber.conf.d/50-choutes-system-sounds.conf

echo "== V3: wireplumber setting node.stream.restore-target = false (all streams)"
cat > /usr/share/wireplumber/wireplumber.conf.d/50-choutes-system-sounds.conf <<'C'
wireplumber.settings = { node.stream.restore-target = false }
C
reboot; all
rm /usr/share/wireplumber/wireplumber.conf.d/50-choutes-system-sounds.conf

echo "== no rule again (pin still saved?)"; reboot; state; all
echo "== V4: clear the saved target in the state file while services are stopped"
stop
f="$HOME/.local/state/wireplumber/stream-properties"
[ -f "$f" ] && python3 - "$f" <<'P'
import sys, json, re
p = sys.argv[1]; out = []
for line in open(p):
    k, sep, v = line.rstrip('\n').partition('=')
    if sep and 'media.role:' in k and v.startswith('{'):
        try:
            d = json.loads(v); d = {a: b for a, b in d.items() if 'target' not in a.lower()}
            v = json.dumps(d)
        except ValueError: pass
    out.append(k + sep + v)
open(p, 'w').write('\n'.join(out) + '\n')
P
for x in "$HOME"/.local/state/wireplumber/*; do echo "   -- ${x##*/}"; sed 's/^/      /' "$x"; done
start; /tmp/ev/notifyd & sleep 1; all
echo "== moved again, then V1 rule with no restart of state (does a live move still work?)"
