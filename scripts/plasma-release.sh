#!/usr/bin/env bash
# Releases a KDE Plasma version for Choutes Project users (works on a PC and in Termux: needs curl and gh).
#
# Usage: scripts/plasma-release.sh            show the released version and the one in Arch
#        scripts/plasma-release.sh release    release the KDE Plasma version that Arch has now
#        scripts/plasma-release.sh VERSION    release this version (for example 6.8.3)
#
# Choutes Project computers install a new KDE Plasma (and the system updates that come with it) only
# after it is released here; until then they wait, at most 14 days after KDE released it.
# The version is published as choutes-plasma.json next to the package repository.
set -euo pipefail
GH_REPO="${GITHUB_REPOSITORY:-Choutes-Project/packages}"
TAG="repo-x86_64"
NAME="choutes-plasma.json"
BASE="https://github.com/${GH_REPO}/releases/download/${TAG}"

arch_version() {
  curl -fsSL --max-time 20 "https://archlinux.org/packages/extra/x86_64/plasma-workspace/json/" \
    | grep -o '"pkgver": *"[^"]*"' | head -n 1 | sed 's/.*"\([^"]*\)"$/\1/'
}
released_version() {
  curl -fsSL --max-time 20 "${BASE}/${NAME}" 2>/dev/null | grep -o '"plasma": *"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' || true
}

arch="$(arch_version || true)"
current="$(released_version)"
echo "Released for Choutes Project: ${current:-none}"
echo "KDE Plasma in Arch:     ${arch:-unknown}"

case "${1:-}" in
  "") exit 0 ;;
  release) want="${arch}" ;;
  *) want="$1" ;;
esac
[[ "${want}" =~ ^[0-9]+(\.[0-9]+){1,3}$ ]] || { echo "error: not a KDE Plasma version: ${want:-?}" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
printf '{"plasma": "%s"}\n' "${want}" > "${tmp}/${NAME}"
# Computers installed before the packages were renamed to choutes-* read the earlier name.
cp "${tmp}/${NAME}" "${tmp}/choutesos-plasma.json"
gh release upload "${TAG}" -R "${GH_REPO}" --clobber "${tmp}/${NAME}" "${tmp}/choutesos-plasma.json"
echo "Released KDE Plasma ${want} for Choutes Project. Computers get it at their next update check."
