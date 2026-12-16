#!/usr/bin/env bash
# Finds the newest Microsoft-signed shim of Fedora (shim-x64) on Fedora's build server, downloads it
# and prints its address and SHA-256, so that the package shim-signed can pin it.
set -euo pipefail
out="${1:?output dir}"; mkdir -p "$out"
base=https://kojipkgs.fedoraproject.org/packages/shim
ver="$(curl -fsSL "$base/" | grep -oE 'href="[0-9]+(\.[0-9]+)*/"' | grep -oE '[0-9]+(\.[0-9]+)*' | sort -V | tail -1)"
rel="$(curl -fsSL "$base/$ver/" | grep -oE 'href="[0-9]+/"' | grep -oE '[0-9]+' | sort -n | tail -1)"
url="$base/$ver/$rel/x86_64/shim-x64-$ver-$rel.x86_64.rpm"
curl -fsSL -o "$out/shim.rpm" "$url"
echo "SHIM_URL=$url"
echo "SHIM_SHA256=$(sha256sum "$out/shim.rpm" | cut -d' ' -f1)"
mkdir -p "$out/x"; (cd "$out/x" && bsdtar -xf ../shim.rpm)
find "$out/x" -name '*.efi' -o -name '*.EFI' -o -name '*.CSV' | sort
