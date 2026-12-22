#!/bin/sh
# Makes choutes-plasma-theme-glass-<version>.tar.gz: the glass Plasma style (make.py) and the
# ChoutesOS widgets (plasmoids/). Usage: tarball.sh <version>
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
out="$(mktemp -d)"
python3 "${here}/make.py" "${out}/glass"
cp -a "${here}/plasmoids" "${out}/plasmoids"
tar -C "${out}" --sort=name --owner=0 --group=0 --numeric-owner --mtime='2026-12-22 00:00Z' \
  -czf "${here}/../../packages/choutes-plasma-theme/choutes-plasma-theme-glass-$1.tar.gz" glass plasmoids
rm -rf "${out}"
