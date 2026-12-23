#!/usr/bin/env bash
# Sets the screen of the Plasma session to a size (WIDTHxHEIGHT) and a scale (1, 1.25 ...),
# as in Display Configuration. Run as the user of the session.
size="$1" scale="${2:-1}"
plain() { kscreen-doctor -o | sed 's/\x1b\[[0-9;]*m//g'; }
output=$(plain | grep -m1 -o "Output: [0-9]*" | grep -o "[0-9]*")
mode=$(plain | grep -o "[0-9]*:${size}@[0-9.]*" | head -1 | cut -d: -f1)
[[ -n "${mode}" ]] || { echo "no mode ${size}"; plain | grep -i modes; exit 1; }
kscreen-doctor "output.${output}.mode.${mode}" "output.${output}.scale.${scale}"
sleep 6
plain | grep -iE "^Output|Geometry|Scale" | head -4
