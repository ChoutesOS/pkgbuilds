#!/usr/bin/env bash
# Signs and publishes prebuilt x86_64 packages (GitHub Actions, .github/workflows/publish-kernel.yml and publish-compiled.yml).
# Each package is named with the SHA-256 that its build reported, and is refused if it differs.
# The current repository database is downloaded and checked; the packages are added to it.
# A package that is already in the database at the same version is refused, so a published
# file is never replaced by different bytes under the same name. Older versions of a package
# that is added are removed from the release after the new database is up.
# REMOVE names packages that leave the repository for good (their database entry, then their
# files); a package that another package of the repository still needs is refused.
#
# Environment: ARTIFACT_DIR (the downloaded packages), PACKAGES ("sha256:file ..."), REMOVE ("name ..."),
# GPG_SIGNING_KEY (the signing subkey), GH_TOKEN (may upload to ChoutesOS/packages).
set -euo pipefail

REPO_NAME="choutes"
TAG="repo-x86_64"
GH_REPO="${PUBLISH_REPOSITORY:-ChoutesOS/packages}"
FPR="45EE66CD70D6F24F3188C04B9E96425D7F3A3F8A"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
OUT="${WORK:?}/out"
mkdir -p "${OUT}"
die() { echo "error: $*" >&2; exit 1; }

[[ -n "${GPG_SIGNING_KEY:-}" ]] || die "the GPG_SIGNING_KEY secret is missing"
[[ -n "${GH_TOKEN:-}" ]] || die "the PACKAGES_TOKEN secret is missing"
[[ -d "${ARTIFACT_DIR:-}" ]] || die "no artifact folder"
read -r -a items <<<"${PACKAGES:-}"
read -r -a remove <<<"${REMOVE:-}"
(( ${#items[@]} + ${#remove[@]} > 0 )) || die "no package was named"
for n in "${remove[@]}"; do
  [[ "${n}" =~ ^[a-z0-9][a-z0-9.+_-]*$ ]] || die "not a package name: ${n}"
  [[ "${n}" =~ ^(choutes-keyring|choutes-release|choutes-apps|choutes-settings|choutes-branding)$ ]] && die "${n} cannot be removed here"
done

echo "==> Checking the packages"
built=(); names=()
for it in "${items[@]}"; do
  sum="${it%%:*}"; f="${it#*:}"
  [[ "${sum}" =~ ^[0-9a-f]{64}$ ]] || die "not a SHA-256: ${sum}"
  [[ "${f}" =~ ^[a-z0-9][a-z0-9.+_-]*-x86_64\.pkg\.tar\.zst$ ]] || die "not an x86_64 package file: ${f}"
  [[ -f "${ARTIFACT_DIR}/${f}" ]] || die "${f} is not in the artifact"
  echo "${sum}  ${ARTIFACT_DIR}/${f}" | sha256sum -c --quiet - || die "${f} is not the file that was built and tested"
  if bsdtar -xOf "${ARTIFACT_DIR}/${f}" 2>/dev/null | grep -aq -- '-----BEGIN [A-Z ]*PRIVATE KEY-----'; then
    die "${f} holds a private key; nothing was published"
  fi
  cp "${ARTIFACT_DIR}/${f}" "${OUT}/${f}"
  info="$(bsdtar -xOf "${OUT}/${f}" .PKGINFO)"
  n="$(awk -F' = ' '$1=="pkgname"{print $2}' <<<"${info}")"
  v="$(awk -F' = ' '$1=="pkgver"{print $2}' <<<"${info}")"
  a="$(awk -F' = ' '$1=="arch"{print $2}' <<<"${info}")"
  [[ "${f}" == "${n}-${v}-${a}.pkg.tar.zst" && "${a}" == x86_64 ]] || die "${f} does not match its own package details"
  built+=("${OUT}/${f}"); names+=("${n}")
  echo "ok    ${f}"
done

echo "==> Signing key"
export GNUPGHOME="${WORK}/gnupg"
mkdir -m 700 "${GNUPGHOME}"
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
entries="$(bsdtar -tf "${OUT}/${REPO_NAME}.db.tar.zst")"
old=()
for p in "${built[@]}"; do
  b="$(basename "${p}")"
  if grep -q "^${b%-x86_64.pkg.tar.zst}/" <<<"${entries}"; then
    die "${b} is already published; a published file is never replaced"
  fi
done
for n in "${names[@]}"; do
  f="$( { bsdtar -xOf "${OUT}/${REPO_NAME}.db.tar.zst" --include "${n}-*/desc" 2>/dev/null || true; } \
       | awk -v want="${n}" '/^%FILENAME%/{getline; file=$0} /^%NAME%/{getline; if ($0==want && !done) {print file; done=1}}' || true)"
  [[ -n "${f}" ]] && old+=("${f}")
done
gone=()
for n in "${remove[@]}"; do
  for a in "${names[@]}"; do [[ "${a}" != "${n}" ]] || die "${n} is both added and removed"; done
  f="$( { bsdtar -xOf "${OUT}/${REPO_NAME}.db.tar.zst" --include "${n}-*/desc" 2>/dev/null || true; } \
       | awk -v want="${n}" '/^%FILENAME%/{getline; file=$0} /^%NAME%/{getline; if ($0==want && !done) {print file; done=1}}' || true)"
  [[ -n "${f}" ]] || die "${n} is not in the repository"
  gone+=("${f}")
done

echo "==> Signing and adding to the database"
for p in "${built[@]}"; do sign "${p}"; done
(( ${#remove[@]} == 0 )) || repo-remove "${OUT}/${REPO_NAME}.db.tar.zst" "${remove[@]}"
(( ${#built[@]} == 0 )) || repo-add "${OUT}/${REPO_NAME}.db.tar.zst" "${built[@]}"
for kind in db files; do
  sign "${OUT}/${REPO_NAME}.${kind}.tar.zst"
  # GitHub release assets cannot be symbolic links, so use real copies (cp -f replaces repo-add's links).
  cp --remove-destination "${OUT}/${REPO_NAME}.${kind}.tar.zst" "${OUT}/${REPO_NAME}.${kind}"
  cp --remove-destination "${OUT}/${REPO_NAME}.${kind}.tar.zst.sig" "${OUT}/${REPO_NAME}.${kind}.sig"
done
entries="$(bsdtar -tf "${OUT}/${REPO_NAME}.db.tar.zst")"
for p in "${built[@]}"; do
  b="$(basename "${p}")"
  grep -q "^${b%-x86_64.pkg.tar.zst}/" <<<"${entries}" || die "${b} is not in the new database"
done
# Every dependency of the new packages that names an exact version must be met by the repository.
ddir="${WORK}/db"; mkdir -p "${ddir}"; bsdtar -xf "${OUT}/${REPO_NAME}.db.tar.zst" -C "${ddir}"
# A removed package is gone from the database, and no package that stays needs it.
for n in "${remove[@]}"; do
  if awk -v want="${n}" 'FNR==1{sec=""} /^%[A-Z0-9]+%$/{sec=$0; next} sec=="%NAME%" && $0==want {f=1} END{exit !f}' "${ddir}"/*/desc; then
    die "${n} is still in the new database"
  fi
  need="$(awk -v want="${n}" 'FNR==1{sec=""} /^%[A-Z0-9]+%$/{sec=$0; next}
           sec=="%NAME%" && $0!="" {name=$0} sec=="%DEPENDS%" && $0!="" {d=$0; sub(/[<>=].*/, "", d); if (d==want) print name}' "${ddir}"/*/desc | sort -u | tr '\n' ' ')"
  [[ -z "${need}" ]] || die "${n} is still needed by: ${need}"
  echo "removed ${n}"
done
for p in "${built[@]}"; do
  while read -r dep; do
    [[ -n "${dep}" ]] || continue
    dn="${dep%%=*}"; dv="${dep#*=}"
    have="$(awk -v want="${dn}" 'FNR==1{sec=""} /^%[A-Z0-9]+%$/{sec=$0; next} sec=="%NAME%" && $0==want {print FILENAME}' "${ddir}"/*/desc | head -1)"
    if [[ -z "${have}" ]]; then
      # No package of that name: a package that provides it at exactly that version also meets it.
      prov="$(awk -v want="${dep}" 'FNR==1{sec=""} /^%[A-Z0-9]+%$/{sec=$0; next} sec=="%NAME%" && $0!="" {name=$0} sec=="%PROVIDES%" && $0==want {print name}' "${ddir}"/*/desc | head -1)"
      [[ -n "${prov}" ]] || die "$(basename "${p}") needs ${dep}, which no package of the repository has or provides"
      echo "ok    $(basename "${p}") needs ${dep}: provided by ${prov}"
      continue
    fi
    hv="$(awk '/^%VERSION%/{getline; print; exit}' "${have}")"
    [[ "${hv%-*}" == "${dv}" || "${hv}" == "${dv}" ]] || die "$(basename "${p}") needs ${dep}, the repository has ${dn} ${hv}"
    echo "ok    $(basename "${p}") needs ${dep}: ${dn} ${hv}"
  done < <(bsdtar -xOf "${p}" .PKGINFO | awk -F' = ' '$1=="depend" && $2 ~ /=/ && $2 !~ /[<>]/ {print $2}')
done
python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "${ROOT}/notes.json" || die "notes.json is not valid JSON"
cp "${ROOT}/notes.json" "${OUT}/${REPO_NAME}-notes.json"
python3 "${ROOT}/scripts/repo-index.py" "${OUT}/${REPO_NAME}.files.tar.zst" "${OUT}" "${REPO_NAME}" \
  || die "the index of packages.choutes.com could not be made"

echo "==> Publishing to ${GH_REPO} (release ${TAG})"
# Packages first and the database last, so that the database never points to missing files.
for p in "${built[@]}"; do
  gh release upload "${TAG}" -R "${GH_REPO}" "${p}" "${p}.sig"
  echo "uploaded $(basename "${p}")"
done
gh release upload "${TAG}" -R "${GH_REPO}" --clobber \
  "${OUT}/${REPO_NAME}.db" "${OUT}/${REPO_NAME}.db.sig" "${OUT}/${REPO_NAME}.db.tar.zst" "${OUT}/${REPO_NAME}.db.tar.zst.sig" \
  "${OUT}/${REPO_NAME}.files" "${OUT}/${REPO_NAME}.files.sig" "${OUT}/${REPO_NAME}.files.tar.zst" "${OUT}/${REPO_NAME}.files.tar.zst.sig"
gh release upload "${TAG}" -R "${GH_REPO}" --clobber "${OUT}/${REPO_NAME}-notes.json" \
  "${OUT}/${REPO_NAME}-index.json" "${OUT}/${REPO_NAME}-files.json"
for f in "${gone[@]}"; do
  echo "removing from the repository: ${f}"
  gh release delete-asset "${TAG}" "${f}" -R "${GH_REPO}" --yes || true
  gh release delete-asset "${TAG}" "${f}.sig" -R "${GH_REPO}" --yes || true
done
for f in "${old[@]}"; do
  echo "removing the previous version: ${f}"
  gh release delete-asset "${TAG}" "${f}" -R "${GH_REPO}" --yes || true
  gh release delete-asset "${TAG}" "${f}.sig" -R "${GH_REPO}" --yes || true
done

echo "==> Checking what pacman downloads"
check="${WORK}/check"; mkdir -p "${check}"
curl -fsSL -o "${check}/${REPO_NAME}.db" "https://github.com/${GH_REPO}/releases/download/${TAG}/${REPO_NAME}.db"
curl -fsSL -o "${check}/${REPO_NAME}.db.sig" "https://github.com/${GH_REPO}/releases/download/${TAG}/${REPO_NAME}.db.sig"
gpg --batch --verify "${check}/${REPO_NAME}.db.sig" "${check}/${REPO_NAME}.db" 2>/dev/null || die "the published database is not signed correctly"
entries="$(bsdtar -tf "${check}/${REPO_NAME}.db")"
for p in "${built[@]}"; do
  b="$(basename "${p}")"
  grep -q "^${b%-x86_64.pkg.tar.zst}/" <<<"${entries}" || die "the published database has no ${b}"
  curl -fsSL -o "${check}/${b}" "https://github.com/${GH_REPO}/releases/download/${TAG}/${b}" || die "${b} cannot be downloaded"
  curl -fsSL -o "${check}/${b}.sig" "https://github.com/${GH_REPO}/releases/download/${TAG}/${b}.sig" || die "${b}.sig cannot be downloaded"
  gpg --batch --verify "${check}/${b}.sig" "${check}/${b}" 2>/dev/null || die "${b} as downloaded is not signed correctly"
  echo "published: ${b}"
done
for n in "${remove[@]}"; do
  ! grep -q "^${n}-[^-/]*-[^-/]*/" <<<"${entries}" || die "the published database still has ${n}"
done
(cd "${OUT}" && sha256sum "${REPO_NAME}.db.tar.zst" "${REPO_NAME}.files.tar.zst")
echo "PUBLISHED OK"
