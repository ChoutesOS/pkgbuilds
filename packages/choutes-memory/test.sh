#!/bin/sh
# Build-time check: the library loads in any program without changing it, and is removed from the
# environment only in the programs it is meant for.
set -e
lib="$1"
out="$(LD_PRELOAD="$lib" sh -c 'echo "$LD_PRELOAD"')"
[ "$out" = "$lib" ] || { echo "other programs must keep LD_PRELOAD"; exit 1; }
d="$(mktemp -d)"; cp "$(command -v bash)" "$d/plasmashell"
out="$(LD_PRELOAD="$lib" "$d/plasmashell" -c 'echo "${LD_PRELOAD:-gone}"')"
[ "$out" = "gone" ] || { rm -rf "$d"; echo "plasmashell must drop LD_PRELOAD (bash)"; exit 1; }
cp "$(command -v printenv)" "$d/plasmashell"
out="$(LD_PRELOAD="$lib" "$d/plasmashell" LD_PRELOAD || echo gone)"
rm -rf "$d"
[ "$out" = "gone" ] || { echo "plasmashell must drop LD_PRELOAD"; exit 1; }
echo "choutes-trim: ok"
