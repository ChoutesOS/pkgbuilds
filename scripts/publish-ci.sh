#!/usr/bin/env bash
# Builds, signs, and publishes some Choutes Project packages (GitHub Actions, .github/workflows/publish.yml).
# The current repository database is downloaded and checked; only the named packages are added
# to it, and their previous files are removed. Everything else in the repository stays as it is.
#
# Environment: PACKAGES (package folders), REMOVE (packages that Choutes Project no longer offers: their
# folder is gone; they are taken out of the database and the release), GPG_SIGNING_KEY (the
# signing subkey, from the repository secret), GH_TOKEN (may upload to Choutes-Project/packages).
set -euo pipefail

REPO_NAME="choutes"
TAG="repo-x86_64"
GH_REPO="${PUBLISH_REPOSITORY:-Choutes-Project/packages}"
FPR="45EE66CD70D6F24F3188C04B9E96425D7F3A3F8A"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
chmod 755 "${WORK}"          # the build user reads the sources here (the key folder below stays private)
OUT="${WORK}/out"
mkdir -p "${OUT}"
die() { echo "error: $*" >&2; exit 1; }
export PACKAGER="Choutes Project <admin@choutes.com>"   # shown as the packager of every package

[[ -n "${GPG_SIGNING_KEY:-}" ]] || die "the GPG_SIGNING_KEY secret is missing"
[[ -n "${GH_TOKEN:-}" ]] || die "the PACKAGES_TOKEN secret is missing"
read -r -a names <<<"${PACKAGES:-}"
read -r -a removes <<<"${REMOVE:-}"
(( ${#names[@]} + ${#removes[@]} > 0 )) || die "no package was named"
for n in "${removes[@]}"; do
  [[ "${n}" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "not a package name: ${n}"
  [[ ! -e "${ROOT}/packages/${n}" ]] || die "${n} still has a folder in packages/; only withdrawn packages are removed"
done
for n in "${names[@]}"; do
  [[ "${n}" =~ ^[a-z0-9][a-z0-9-]*$ && -f "${ROOT}/packages/${n}/PKGBUILD" ]] || die "not a Choutes Project package: ${n}"
  grep -qE "^arch=\('any'\)" "${ROOT}/packages/${n}/PKGBUILD" || die "${n} is built on the PC (only packages for any architecture are built here)"
done

echo "==> Signing key"
export GNUPGHOME="${WORK}/gnupg"
mkdir -m 700 "${GNUPGHOME}"
# The secret holds the exported key, either as text (armored) or in base64.
gpg --batch --quiet --import <<<"${GPG_SIGNING_KEY}" 2>/dev/null \
  || base64 -d <<<"${GPG_SIGNING_KEY}" | gpg --batch --quiet --import \
  || die "the GPG_SIGNING_KEY secret is not a key that gpg can read"
SIGN_SUB="$(gpg --batch --with-colons --with-subkey-fingerprints --list-secret-keys "${FPR}" \
  | awk -F: '$1=="ssb" && $2!~/[er]/ && $12~/s/ {want=1; next} want && $1=="fpr" {print $10; exit}')"
[[ -n "${SIGN_SUB}" ]] || die "the secret has no signing subkey of ${FPR}"
sign() {
  gpg --batch --yes --pinentry-mode loopback --passphrase '' \
    --detach-sign --no-armor --local-user "${SIGN_SUB}!" --output "$1.sig" "$1"
}
echo "signing with subkey ${SIGN_SUB}"

echo "==> Current repository database"
( cd "${OUT}" && gh release download "${TAG}" -R "${GH_REPO}" \
    -p "${REPO_NAME}.db.tar.zst" -p "${REPO_NAME}.db.tar.zst.sig" \
    -p "${REPO_NAME}.files.tar.zst" -p "${REPO_NAME}.files.tar.zst.sig" )
for kind in db files; do
  gpg --batch --verify "${OUT}/${REPO_NAME}.${kind}.tar.zst.sig" "${OUT}/${REPO_NAME}.${kind}.tar.zst" 2>/dev/null \
    || die "the published ${kind} database is not signed by the Choutes Project key; nothing was published"
done
# The packages that the folders make (a folder can make several, for example choutes-apps).
pkgnames=()
for n in "${names[@]}"; do
  mapfile -t -O "${#pkgnames[@]}" pkgnames < <(cd "${ROOT}/packages/${n}" && bash -c 'source PKGBUILD; printf "%s\n" "${pkgname[@]}"')
done
for n in "${pkgnames[@]}"; do [[ "${n}" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "unsupported package name: ${n}"; done
echo "packages: ${pkgnames[*]:-none}"
for n in "${removes[@]}"; do
  for p in "${pkgnames[@]}"; do [[ "${p}" == "${n}" ]] && die "${n} is built and removed at the same time"; done
done
# The files of the versions that are replaced (removed from the release after the upload).
old=()
for n in "${pkgnames[@]}"; do
  f="$( { bsdtar -xOf "${OUT}/${REPO_NAME}.db.tar.zst" --include "${n}-*/desc" 2>/dev/null || true; } \
       | awk -v want="${n}" '/^%FILENAME%/{getline; file=$0} /^%NAME%/{getline; if ($0==want && !done) {print file; done=1}}' || true)"
  [[ -n "${f}" ]] && old+=("${f}")
done
gone=()      # the files of the removed packages
gone_names=()
for n in "${removes[@]}"; do
  f="$( { bsdtar -xOf "${OUT}/${REPO_NAME}.db.tar.zst" --include "${n}-*/desc" 2>/dev/null || true; } \
       | awk -v want="${n}" '/^%FILENAME%/{getline; file=$0} /^%NAME%/{getline; if ($0==want && !done) {print file; done=1}}' || true)"
  if [[ -n "${f}" ]]; then gone+=("${f}"); gone_names+=("${n}"); else echo "${n} is not in the database (already removed)"; fi
done

echo "==> Building ${names[*]:-nothing}"
# Old package folders can be left in the database: only the named packages change.
# The tools that the packages need to be built (makedepends); makepkg itself runs with --nodeps.
make=()
for n in "${names[@]}"; do
  mapfile -t -O "${#make[@]}" make < <(cd "${ROOT}/packages/${n}" && bash -c 'source PKGBUILD; for m in "${makedepends[@]}"; do echo "${m}"; done')
done
if (( ${#make[@]} > 0 )); then
  for m in "${make[@]}"; do [[ "${m}" =~ ^[a-z0-9@._+-]+$ ]] || die "unsupported makedepends entry: ${m}"; done
  pacman -S --needed --noconfirm -- "${make[@]}"
fi
useradd -m builder 2>/dev/null || true
cp -r "${ROOT}" "${WORK}/src"
chown -R builder: "${WORK}/src" "${OUT}"
for n in "${names[@]}"; do
  runuser -u builder -- env HOME=/home/builder GNUPGHOME=/home/builder/.gnupg \
    bash -c "cd '${WORK}/src/packages/${n}' && PKGDEST='${OUT}' makepkg --nodeps --force --noconfirm --clean --cleanbuild"
done
shopt -s nullglob
built=()
for n in "${names[@]}"; do
  ver="$(cd "${WORK}/src/packages/${n}" && bash -c 'source PKGBUILD; echo "${pkgver}-${pkgrel}"')"
  for p in $(cd "${WORK}/src/packages/${n}" && bash -c 'source PKGBUILD; printf "%s\n" "${pkgname[@]}"'); do
    f="${p}-${ver}-any.pkg.tar.zst"
    [[ -f "${OUT}/${f}" ]] || die "${f} was not built"
    [[ "${f}" =~ ^[A-Za-z0-9._-]+$ ]] || die "unsupported character in ${f}"
    built+=("${OUT}/${f}")
  done
done

echo "==> Signing and adding to the database"
for p in "${built[@]}"; do sign "${p}"; done
(( ${#built[@]} > 0 )) && repo-add "${OUT}/${REPO_NAME}.db.tar.zst" "${built[@]}"
if (( ${#gone[@]} > 0 )); then
  repo-remove "${OUT}/${REPO_NAME}.db.tar.zst" "${gone_names[@]}"
fi
for kind in db files; do
  sign "${OUT}/${REPO_NAME}.${kind}.tar.zst"
  # GitHub release assets cannot be symbolic links, so use real copies.
  rm -f "${OUT}/${REPO_NAME}.${kind}" "${OUT}/${REPO_NAME}.${kind}.sig"
  cp "${OUT}/${REPO_NAME}.${kind}.tar.zst" "${OUT}/${REPO_NAME}.${kind}"
  cp "${OUT}/${REPO_NAME}.${kind}.tar.zst.sig" "${OUT}/${REPO_NAME}.${kind}.sig"
done
entries="$(bsdtar -tf "${OUT}/${REPO_NAME}.db.tar.zst")"
for p in "${built[@]}"; do
  grep -q "^$(basename "${p%-any.pkg.tar.zst}")/" <<<"${entries}" || die "$(basename "${p}") is not in the new database"
done
for n in "${removes[@]}"; do
  ! grep -qE "^${n}-[^-]+-[^-]+/" <<<"${entries}" || die "${n} is still in the new database"
done
python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "${ROOT}/notes.json" || die "notes.json is not valid JSON"
cp "${ROOT}/notes.json" "${OUT}/${REPO_NAME}-notes.json"
# The details and the files of every package, for packages.choutes.com.
python3 "${ROOT}/scripts/repo-index.py" "${OUT}/${REPO_NAME}.files.tar.zst" "${OUT}" "${REPO_NAME}" \
  || die "the index of packages.choutes.com could not be made"

echo "==> Publishing to ${GH_REPO} (release ${TAG})"
# Packages first and the database last, so that the database never points to missing files.
up=()
for p in "${built[@]}"; do up+=("${p}" "${p}.sig"); done
(( ${#up[@]} > 0 )) && gh release upload "${TAG}" -R "${GH_REPO}" --clobber "${up[@]}"
gh release upload "${TAG}" -R "${GH_REPO}" --clobber \
  "${OUT}/${REPO_NAME}.db" "${OUT}/${REPO_NAME}.db.sig" "${OUT}/${REPO_NAME}.db.tar.zst" "${OUT}/${REPO_NAME}.db.tar.zst.sig" \
  "${OUT}/${REPO_NAME}.files" "${OUT}/${REPO_NAME}.files.sig" "${OUT}/${REPO_NAME}.files.tar.zst" "${OUT}/${REPO_NAME}.files.tar.zst.sig"
gh release upload "${TAG}" -R "${GH_REPO}" --clobber "${OUT}/${REPO_NAME}-notes.json" \
  "${OUT}/${REPO_NAME}-index.json" "${OUT}/${REPO_NAME}-files.json"
for f in "${old[@]}"; do
  for p in "${built[@]}"; do [[ "$(basename "${p}")" == "${f}" ]] && continue 2; done
  echo "removing the previous version: ${f}"
  gh release delete-asset "${TAG}" "${f}" -R "${GH_REPO}" --yes || true
  gh release delete-asset "${TAG}" "${f}.sig" -R "${GH_REPO}" --yes || true
done
# The removed packages: after the database, so that it never points to missing files.
for f in "${gone[@]}"; do
  echo "removing the withdrawn package: ${f}"
  gh release delete-asset "${TAG}" "${f}" -R "${GH_REPO}" --yes || true
  gh release delete-asset "${TAG}" "${f}.sig" -R "${GH_REPO}" --yes || true
done

echo "==> Checking what pacman downloads"
check="${WORK}/check"
mkdir -p "${check}"
curl -fsSL -o "${check}/${REPO_NAME}.db" "https://github.com/${GH_REPO}/releases/download/${TAG}/${REPO_NAME}.db"
curl -fsSL -o "${check}/${REPO_NAME}.db.sig" "https://github.com/${GH_REPO}/releases/download/${TAG}/${REPO_NAME}.db.sig"
gpg --batch --verify "${check}/${REPO_NAME}.db.sig" "${check}/${REPO_NAME}.db" 2>/dev/null || die "the published database is not signed correctly"
entries="$(bsdtar -tf "${check}/${REPO_NAME}.db")"
for p in "${built[@]}"; do
  b="$(basename "${p}")"
  grep -q "^${b%-any.pkg.tar.zst}/" <<<"${entries}" || die "the published database has no ${b}"
  curl -fsSL -r 0-1023 -o /dev/null "https://github.com/${GH_REPO}/releases/download/${TAG}/${b}" || die "${b} cannot be downloaded"
  echo "published: ${b}"
done
for n in "${removes[@]}"; do
  ! grep -qE "^${n}-[^-]+-[^-]+/" <<<"${entries}" || die "the published database still has ${n}"
  echo "removed: ${n}"
done
echo "PUBLISHED OK"
