#!/usr/bin/env bash
# Runs in an archlinux container: builds the GRUB of ChoutesOS for shim with Arch Linux's GRUB.
# $1 = work dir (shared with the runner), $2 = SBAT file to use, or "" for the one GRUB ships.
set -euo pipefail
W="$1"; SB="${2:-}"
pacman -Sy --noconfirm --needed grub >/dev/null
echo "grub: $(pacman -Q grub)"
if [[ -r /usr/share/grub/sbat.csv ]]; then echo "Arch GRUB ships sbat.csv:"; cat /usr/share/grub/sbat.csv; else echo "Arch GRUB ships no sbat.csv"; fi
cat > "$W/early.cfg" <<'CFG'
search --no-floppy --file --set=root /boot/grub/grub.cfg
set prefix=($root)/boot/grub
configfile $prefix/grub.cfg
CFG
args=(--out "$W/grubx64.efi" --early-cfg "$W/early.cfg"); [[ -n "$SB" ]] && args+=(--sbat "$SB")
"$W/choutes-grub-image" "${args[@]}"
# Every module that the scripts of grub-mkconfig may load, for the boot menu of the test: with
# Secure Boot on, none may print "prohibited by secure boot policy".
grep -ohE '(^|[[:space:];])insmod[[:space:]]+[A-Za-z0-9_]+' /etc/grub.d/* /usr/share/grub/grub-mkconfig_lib \
  | awk '{print $NF}' | sort -u | while read -r m; do [[ -e /usr/lib/grub/x86_64-efi/$m.mod ]] && echo "$m"; done > "$W/insmods.txt"
echo "modules that grub-mkconfig may load: $(tr '\n' ' ' < "$W/insmods.txt")"
cp /usr/share/grub/unicode.pf2 "$W/unicode.pf2"
chmod -R a+rw "$W"
