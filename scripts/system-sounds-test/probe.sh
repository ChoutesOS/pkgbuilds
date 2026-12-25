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

fail=0
check() { # label expected(default|HDMI) command...
  local l=$1 want=$2; shift 2; local r; r=$(where "$l" "$@"); echo "$r"
  [[ "$r" == *"-> $want" ]] || { echo "   FAIL: $l should play on $want"; fail=1; }
}
sounds() { # expected
  check "system sound (event)" "$1" paplay --property=media.role=event $snd
  check "start of session" "$1" /usr/lib/plasma-startup-sound
  check "sign out (exitkde)" "$1" /tmp/ev/event plasma_workspace exitkde
}
conf=/usr/share/wireplumber/wireplumber.conf.d/50-choutes-system-sounds.conf
start; /tmp/ev/notifyd & sleep 1
echo "== fresh account, no rule"; check "music (no role)" default paplay $snd; sounds default
echo "== a system sound is moved to HDMI once, then the computer restarts (no rule: the bug)"
paplay --property=media.role=event $snd & pp=$!; sleep 0.3
pactl move-sink-input "$(pactl list sink-inputs short | awk 'NR==1{print $1}')" hdmi; wait $pp; sleep 2
reboot; state; check "music (no role)" default paplay $snd; sounds HDMI
echo "== ChoutesOS rule installed from the package source, restart"
install -Dm644 /src/packages/choutes-plasma-theme/choutes-system-sounds.conf "$conf"
reboot; state; check "music (no role)" default paplay $snd; sounds default
echo "== the volume set for system sounds (30%) is still kept after a restart"
paplay --property=media.role=event $snd & pp=$!; sleep 0.3
pactl set-sink-input-volume "$(pactl list sink-inputs short | awk 'NR==1{print $1}')" 30%; wait $pp; sleep 2
reboot
grep -q 'media.role:Notification=.*"channelVolumes":\[0.02' "$HOME/.local/state/wireplumber/stream-properties" \
  && echo "   volume kept" || { echo "   FAIL: volume not kept"; grep -i notification "$HOME/.local/state/wireplumber/stream-properties"; fail=1; }
sounds default
echo "== the output the user picked as default is followed (default switched to HDMI)"
pactl set-default-sink hdmi; sleep 1; sounds HDMI; pactl set-default-sink out; sleep 1
stop
[ $fail = 0 ] && echo "PROBE OK" || { echo "PROBE FAILED"; exit 1; }
