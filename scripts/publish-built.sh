#!/usr/bin/env bash
# Signs packages that are already built and publishes them as a complete Choutes Project pacman
# repository (used for a release, after the packages were built and checked on the PC).
#
# Usage: scripts/publish-built.sh DIR
#   DIR  folder with the built packages (*.pkg.tar.zst); the signed repository is made in
#        DIR/signed and published from there.
#
# Environment:
#   GPG_FINGERPRINT  Fingerprint of the Choutes Project signing key (default: the project key).
#   GNUPGHOME        Keyring that holds the signing subkey (default: that of the user).
#   TAG              Release that pacman reads (default: repo-x86_64).
#   GITHUB_REPOSITORY  Repository of that release (default: Choutes-Project/packages).
#   LEGACY=1         Also publish the database under the earlier name (choutesos), so that
#                    computers installed before the packages were renamed update to them.
#   PRUNE=1          Remove the files of the release that the new database no longer lists.
#                    Without it nothing is removed and no file is replaced: computers that still
#                    read the earlier database keep finding everything it lists.
#   PLASMA=VERSION   Also publish the released KDE Plasma version (choutes-plasma.json).
#   PUBLISH=0        Only sign and make the repository (no upload).
set -euo pipefail

REPO_NAME="choutes"
LEGACY_NAME="choutesos"
FPR="${GPG_FINGERPRINT:-45EE66CD70D6F24F3188C04B9E96425D7F3A3F8A}"
TAG="${TAG:-repo-x86_64}"
GH_REPO="${GITHUB_REPOSITORY:-Choutes-Project/packages}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$(cd "${1:?usage: $0 DIR}" && pwd)"
OUT="${SRC}/signed"
die() { echo "error: $*" >&2; exit 1; }

shopt -s nullglob
pkgs=("${SRC}"/*.pkg.tar.zst)
(( ${#pkgs[@]} > 0 )) || die "no packages in ${SRC}"
for p in "${pkgs[@]}"; do
  [[ "$(basename "${p}")" =~ ^[A-Za-z0-9._-]+$ ]] || die "unsupported character in $(basename "${p}")"
  [[ -s "${p}" ]] || die "$(basename "${p}") is empty"
done

SIGN_SUB="$(gpg --batch --with-colons --with-subkey-fingerprints --list-secret-keys "${FPR}" 2>/dev/null \
  | awk -F: '$1=="ssb" && $2!~/[er]/ && $12~/s/ {want=1; next} want && $1=="fpr" {print $10; exit}')"
[[ -n "${SIGN_SUB}" ]] || die "the signing subkey of ${FPR} is not in this keyring"
sign() {
  gpg --batch --yes --pinentry-mode loopback --passphrase '' \
    --detach-sign --no-armor --local-user "${SIGN_SUB}!" --output "$1.sig" "$1"
}
echo "==> Signing with subkey ${SIGN_SUB}"
rm -rf "${OUT}"
mkdir -p "${OUT}"
for p in "${pkgs[@]}"; do
  cp "${p}" "${OUT}/"
  sign "${OUT}/$(basename "${p}")"
done
repo-add -q "${OUT}/${REPO_NAME}.db.tar.zst" "${OUT}"/*.pkg.tar.zst
for kind in db files; do
  sign "${OUT}/${REPO_NAME}.${kind}.tar.zst"
  # GitHub release assets cannot be symbolic links: real copies.
  rm -f "${OUT}/${REPO_NAME}.${kind}" "${OUT}/${REPO_NAME}.${kind}.sig"
  cp "${OUT}/${REPO_NAME}.${kind}.tar.zst" "${OUT}/${REPO_NAME}.${kind}"
  cp "${OUT}/${REPO_NAME}.${kind}.tar.zst.sig" "${OUT}/${REPO_NAME}.${kind}.sig"
  if [[ "${LEGACY:-0}" == 1 ]]; then
    cp "${OUT}/${REPO_NAME}.${kind}" "${OUT}/${LEGACY_NAME}.${kind}"
    cp "${OUT}/${REPO_NAME}.${kind}.sig" "${OUT}/${LEGACY_NAME}.${kind}.sig"
  fi
done
rm -f "${OUT}"/*.old "${OUT}"/*.old.sig
python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "${ROOT}/notes.json" || die "notes.json is not valid JSON"
cp "${ROOT}/notes.json" "${OUT}/${REPO_NAME}-notes.json"
# The details and the files of every package, for packages.choutes.com.
python3 "${ROOT}/scripts/repo-index.py" "${OUT}/${REPO_NAME}.files.tar.zst" "${OUT}" "${REPO_NAME}" \
  || die "the index of packages.choutes.com could not be made"
[[ "${LEGACY:-0}" == 1 ]] && cp "${ROOT}/notes.json" "${OUT}/${LEGACY_NAME}-notes.json"
if [[ -n "${PLASMA:-}" ]]; then
  [[ "${PLASMA}" =~ ^[0-9]+(\.[0-9]+){1,3}$ ]] || die "not a KDE Plasma version: ${PLASMA}"
  printf '{"plasma": "%s"}\n' "${PLASMA}" > "${OUT}/${REPO_NAME}-plasma.json"
  [[ "${LEGACY:-0}" == 1 ]] && cp "${OUT}/${REPO_NAME}-plasma.json" "${OUT}/${LEGACY_NAME}-plasma.json"
fi
for sig in "${OUT}"/*.sig; do
  gpg --batch --verify "${sig}" "${sig%.sig}" >/dev/null 2>&1 || die "$(basename "${sig}") does not verify"
done
echo "==> Signed repository: $(ls "${OUT}"/*.pkg.tar.zst | wc -l) packages in ${OUT}"
[[ "${PUBLISH:-1}" == 1 ]] || exit 0

echo "==> Publishing to ${GH_REPO} (release ${TAG})"
if ! gh release view "${TAG}" -R "${GH_REPO}" >/dev/null 2>&1; then
  gh release create "${TAG}" -R "${GH_REPO}" --title "Choutes Project package repository (${TAG})" \
    --notes "Signed pacman repository of Choutes Project. Choutes Project downloads these files itself; they are not meant to be downloaded by hand." \
    --latest=false
fi
mapfile -t existing < <(gh release view "${TAG}" -R "${GH_REPO}" --json assets --jq '.assets[].name')
has() { local n; for n in "${existing[@]}"; do [[ "${n}" == "$1" ]] && return 0; done; return 1; }
up=()
for p in "${OUT}"/*.pkg.tar.zst; do
  b="$(basename "${p}")"
  if has "${b}" && [[ "${PRUNE:-0}" != 1 ]]; then
    # The earlier database may list this file: it is not replaced by another build.
    die "${b} is already published in ${TAG}; give the package a new pkgrel"
  fi
  up+=("${p}" "${p}.sig")
done
# Packages first and the database last, so that the database never points to missing files.
gh release upload "${TAG}" -R "${GH_REPO}" --clobber "${up[@]}"
meta=()
for f in "${OUT}"/*.db "${OUT}"/*.db.sig "${OUT}"/*.db.tar.zst "${OUT}"/*.db.tar.zst.sig \
         "${OUT}"/*.files "${OUT}"/*.files.sig "${OUT}"/*.files.tar.zst "${OUT}"/*.files.tar.zst.sig \
         "${OUT}"/*-notes.json "${OUT}"/*-plasma.json "${OUT}"/*-index.json "${OUT}"/*-files.json; do
  meta+=("${f}")
done
gh release upload "${TAG}" -R "${GH_REPO}" --clobber "${meta[@]}"
if [[ "${PRUNE:-0}" == 1 ]]; then
  for n in "${existing[@]}"; do
    [[ -e "${OUT}/${n}" ]] && continue
    # The released KDE Plasma version is kept unless a new one was given.
    [[ -z "${PLASMA:-}" && "${n}" == *-plasma.json ]] && continue
    echo "removing: ${n}"
    gh release delete-asset "${TAG}" "${n}" -R "${GH_REPO}" --yes || true
  done
fi

echo "==> Checking what pacman downloads"
check="$(mktemp -d)"
trap 'rm -rf "${check}"' EXIT
base="https://github.com/${GH_REPO}/releases/download/${TAG}"
curl -fsSL -o "${check}/${REPO_NAME}.db" "${base}/${REPO_NAME}.db" || die "the database cannot be downloaded"
curl -fsSL -o "${check}/${REPO_NAME}.db.sig" "${base}/${REPO_NAME}.db.sig" || die "the database signature cannot be downloaded"
gpg --batch --verify "${check}/${REPO_NAME}.db.sig" "${check}/${REPO_NAME}.db" >/dev/null 2>&1 \
  || die "the published database is not signed correctly"
entries="$(bsdtar -tf "${check}/${REPO_NAME}.db")"
for p in "${OUT}"/*.pkg.tar.zst; do
  b="$(basename "${p}")"
  grep -q "^${b%-*.pkg.tar.zst}/" <<<"${entries}" || die "the published database has no ${b}"
  curl -fsSL -r 0-1023 -o /dev/null "${base}/${b}" || die "${b} cannot be downloaded"
  echo "published: ${b}"
done
echo "PUBLISHED OK"
