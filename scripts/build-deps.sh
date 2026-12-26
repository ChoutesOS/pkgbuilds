#!/usr/bin/env bash
# Prints the build dependencies of the packages that are compiled (architecture other than
# 'any'), one per line. scripts/release.sh builds without dependency checks, so these must
# be installed first: by the workflow in CI, and with pacman -S --needed on a local system.
# Packages of this repository (choutes-*) are not listed; they are not needed to build.
# Nor are 32-bit libraries (lib32-*): only needed at run time, and the build system has no 32-bit repository.
# With package folders as arguments, only those are read, 'any' packages included.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pkgbuilds=("${ROOT}"/packages/*/PKGBUILD)
(( $# == 0 )) || pkgbuilds=("${@/#/${ROOT}/packages/}"); pkgbuilds=("${pkgbuilds[@]/%\/PKGBUILD/}")
for pkgbuild in "${pkgbuilds[@]}"; do
  [[ "${pkgbuild}" == */PKGBUILD ]] || pkgbuild="${pkgbuild}/PKGBUILD"
  (
    # shellcheck disable=SC1090
    source "${pkgbuild}"
    if [[ " ${arch[*]} " == *" any "* ]]; then
      (( $# == 0 )) && exit 0
      depends=()      # an 'any' package is not compiled: only its build tools are needed
    fi
    printf '%s\n' "${depends[@]}" "${makedepends[@]}"
  )
done | grep -v -e '^choutes-' -e '^lib32-' -e '^$' | sort -u
