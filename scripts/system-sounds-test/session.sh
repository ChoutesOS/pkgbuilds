#!/bin/bash
set -u
fix=$1; fail=0
pipewire >/tmp/pw.log 2>&1 & sleep 1
wireplumber >/tmp/wp.log 2>&1 & sleep 1
pipewire-pulse >/tmp/pp.log 2>&1 & sleep 2
pactl load-module module-null-sink sink_name=out >/dev/null && pactl set-default-sink out
/tmp/ev/notifyd & sleep 1
pactl info | grep -E 'Server Name|Default Sink'

measure() { # label command...
  local label=$1; shift
  parecord --device=out.monitor --file-format=wav /tmp/rec.wav & local rec=$!
  sleep 0.5; timeout 15 "$@" >/tmp/cmd.log 2>&1; sleep 0.5
  kill $rec; wait $rec 2>/dev/null
  local p; p=$(python3 /usr/share/choutes-test/peak.py /tmp/rec.wav 2>/dev/null || echo 0)
  printf '   %-34s peak %6s %s\n' "$label" "$p" "$([ "$p" -gt 300 ] && echo SOUND || echo silent)"
  [ "$p" -gt 300 ]
}
all() { # expect: sound|silent
  local ok=0 n=0
  measure "start of the session" /usr/lib/plasma-startup-sound && ok=$((ok+1)); n=$((n+1))
  measure "sign out / restart (exitkde)" /tmp/ev/event plasma_workspace exitkde && ok=$((ok+1)); n=$((n+1))
  measure "warning notification" /tmp/ev/event plasma_workspace warning && ok=$((ok+1)); n=$((n+1))
  if [ "$1" = sound ]; then [ $ok = $n ] || { echo "   !! expected sound"; fail=1; }
  else echo "   ($ok of $n played)"; fi
}
fresh() { export HOME=$(mktemp -d); mkdir -p "$HOME/.config"; unset XDG_CONFIG_HOME XDG_STATE_HOME; }
w() { kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }

echo "== plain player (other audio works)"
measure "paplay desktop-login" paplay /usr/share/sounds/choutes/stereo/desktop-login.oga || fail=1

echo "== new account"; fresh; all sound
"$fix"; echo "   after fix: kdeglobals $(cat $HOME/.config/kdeglobals 2>/dev/null | tr '\n' ' ')"; all sound

for case in theme enable notifyrc reset; do
  fresh
  case $case in
    theme) echo "== account names a sound theme that is not installed (Choutes)"; w kdeglobals Sounds Theme Choutes ;;
    enable) echo "== account has system sounds switched off"; w kdeglobals Sounds Enable false ;;
    notifyrc) echo "== account keeps its own copy of the events with no sound"
      for e in startkde exitkde warning; do w plasma_workspace.notifyrc Event/$e Action ""; done ;;
    reset) echo "== account has the sound keys reset, which hides the system defaults"
      printf '[Sounds]\nTheme[$d]\nEnable[$d]\n' > "$HOME/.config/kdeglobals"
      printf '[Event/startkde]\nAction[$d]\nSound[$d]\n\n[Event/exitkde]\nAction[$d]\nSound[$d]\n\n[Event/warning]\nAction[$d]\n' > "$HOME/.config/plasma_workspace.notifyrc" ;;
  esac
  [ -f "$HOME/.config/plasma_workspace.notifyrc" ] && { echo " account file:"; sed 's/^/   /' "$HOME/.config/plasma_workspace.notifyrc"; }
  echo " before fix:"; all silent
  "$fix"; [ -f "$HOME/.config/plasma_workspace.notifyrc" ] && { echo " account file after fix:"; sed 's/^/   /' "$HOME/.config/plasma_workspace.notifyrc"; }
  echo " after fix:"; all sound
  v=$(kreadconfig6 --group Sounds --key Theme); echo "   sound theme: $v"; [ "$v" = choutes ] || fail=1
done

echo "== account chose another installed theme (ocean): kept"
fresh; w kdeglobals Sounds Theme ocean; "$fix"
v=$(kreadconfig6 --group Sounds --key Theme); echo "   Theme=$v"; [ "$v" = ocean ] || fail=1

echo "== fix runs once: a later choice of the user is kept"
fresh; "$fix"; w kdeglobals Sounds Enable false; "$fix"
v=$(kreadconfig6 --group Sounds --key Enable); echo "   Enable=$v"; [ "$v" = false ] || fail=1

vol() { python3 /src/scripts/system-sounds-test/volume.py "$@"; }
role() { measure "paplay as a system sound (event)" paplay --property=media.role=event /usr/share/sounds/choutes/stereo/desktop-login.oga; }
for case in "0 1" "3 0"; do
  set -- $case; fresh
  echo "== notification sounds saved at $1% with mute $2 (other audio still plays)"; vol "$1" "$2"
  echo " before fix:"; measure "paplay (music, videos)" paplay /usr/share/sounds/choutes/stereo/desktop-login.oga || fail=1
  role && { echo "   !! expected silence"; fail=1; }; all silent
  "$fix" --audio; echo "   fix exit $?"; vol
  echo " after fix:"; role || fail=1; all sound
done
echo "== notification sounds at 60%: kept"
fresh; vol 60 0; "$fix" --audio; vol
python3 /src/scripts/system-sounds-test/volume.py | grep -qE 'volume (59|60)% mute 0' || fail=1

[ $fail = 0 ] && echo "RESULT: passed" || echo "RESULT: FAILED"
exit $fail
