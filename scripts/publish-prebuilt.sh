#!/usr/bin/env bash
# Signs and publishes prebuilt x86_64 and any packages (GitHub Actions, .github/workflows/publish-kernel.yml and publish-compiled.yml).
# Each package is named with the SHA-256 that its build reported, and is refused if it differs.
# The current repository database is downloaded and checked; the packages are added to it.
# A package that is already in the database at the same version is refused, so a published
# file is never replaced by different bytes under the same name. Older versions of a package
# that is added are removed from the release after the new database is up.
# REMOVE names packages that leave the repository for good (their database entry, then their
# files); a package that another package of the repository still needs is refused.
#
# Channels: CHANNEL=beta adds the packages to the Beta database (release repo-beta-x86_64), which
# users who chose Beta in Settings read; the first Beta publish starts that database as a copy of
# Stable. CHANNEL=stable changes the Stable database (release repo-x86_64), which everyone else
# reads; it takes PROMOTE ("name ...") to move the versions that Beta has of those packages to
# Stable, as they were tested there, and REMOVE. Package files of both channels sit in the
# repo-x86_64 release; a file is removed only once neither database lists it.
#
# Environment: CHANNEL (beta or stable), ARTIFACT_DIR (the downloaded packages), PACKAGES
# ("sha256:file ...", Beta only), PROMOTE ("name ...", Stable only), REMOVE ("name ..."),
# GPG_SIGNING_KEY (the signing subkey), GH_TOKEN (may upload to ChoutesOS/packages).
set -euo pipefail

REPO_NAME="choutes"
TAG="repo-x86_64"          # the package files of both channels, and the Stable database
BETA_TAG="repo-beta-x86_64"
GH_REPO="${PUBLISH_REPOSITORY:-ChoutesOS/packages}"
FPR="45EE66CD70D6F24F3188C04B9E96425D7F3A3F8A"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
OUT="${WORK:?}/out"
mkdir -p "${OUT}"
die() { echo "error: $*" >&2; exit 1; }
stem() { local b="${1%.pkg.tar.zst}"; echo "${b%-*}"; }   # name-version-release of a package file

[[ -n "${GPG_SIGNING_KEY:-}" ]] || die "the GPG_SIGNING_KEY secret is missing"
[[ -n "${GH_TOKEN:-}" ]] || die "the PACKAGES_TOKEN secret is missing"
read -r -a items <<<"${PACKAGES:-}"
read -r -a promote <<<"${PROMOTE:-}"
read -r -a remove <<<"${REMOVE:-}"
case "${CHANNEL:-}" in
  beta)   DB_TAG="${BETA_TAG}"; OTHER_TAG="${TAG}"
          (( ${#promote[@]} == 0 )) || die "packages are promoted to Stable, not to Beta" ;;
  stable) DB_TAG="${TAG}"; OTHER_TAG="${BETA_TAG}"
          (( ${#items[@]} == 0 )) || die "new packages go to Beta first; promote them to Stable once they are tested" ;;
  *)      die "CHANNEL must be beta or stable" ;;
esac
(( ${#items[@]} == 0 )) || [[ -d "${ARTIFACT_DIR:-}" ]] || die "no artifact folder"
(( ${#items[@]} + ${#promote[@]} + ${#remove[@]} > 0 )) || die "no package was named"
for n in "${promote[@]}"; do
  [[ "${n}" =~ ^[a-z0-9][a-z0-9.+_-]*$ ]] || die "not a package name: ${n}"
done
for n in "${remove[@]}"; do
  [[ "${n}" =~ ^[a-z0-9][a-z0-9.+_-]*$ ]] || die "not a package name: ${n}"
  [[ "${n}" =~ ^(choutes-keyring|choutes-release|choutes-apps|choutes-settings|choutes-branding)$ ]] && die "${n} cannot be removed here"
done

echo "==> Checking the packages"
built=(); names=()
for it in "${items[@]}"; do
  sum="${it%%:*}"; f="${it#*:}"
  [[ "${sum}" =~ ^[0-9a-f]{64}$ ]] || die "not a SHA-256: ${sum}"
  [[ "${f}" =~ ^[a-z0-9][a-z0-9.+_-]*-(x86_64|any)\.pkg\.tar\.zst$ ]] || die "not an x86_64 or any package file: ${f}"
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
  [[ "${f}" == "${n}-${v}-${a}.pkg.tar.zst" && ( "${a}" == x86_64 || "${a}" == any ) ]] || die "${f} does not match its own package details"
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

# get_db TAG DIR: the signed databases of one channel, checked.
get_db() {
  mkdir -p "$2"
  ( cd "$2" && gh release download "$1" -R "${GH_REPO}" \
      -p "${REPO_NAME}.db.tar.zst" -p "${REPO_NAME}.db.tar.zst.sig" \
      -p "${REPO_NAME}.files.tar.zst" -p "${REPO_NAME}.files.tar.zst.sig" )
  for kind in db files; do
    gpg --batch --verify "$2/${REPO_NAME}.${kind}.tar.zst.sig" "$2/${REPO_NAME}.${kind}.tar.zst" 2>/dev/null \
      || die "the ${kind} database of ${1} is not signed by the Choutes Project key; nothing was published"
  done
}
# file_of DB NAME: the package file that a database lists for NAME.
file_of() {
  { bsdtar -xOf "$1" --include "$2-*/desc" 2>/dev/null || true; } \
    | awk -v want="$2" '/^%FILENAME%/{getline; file=$0} /^%NAME%/{getline; if ($0==want && !done) {print file; done=1}}' || true
}

# has_db TAG: the release holds a database. (The list is read whole first: with pipefail, grep -q
# could end the pipe early and make a release that has one look as if it had none.)
has_db() { local names; names="$(gh release view "$1" -R "${GH_REPO}" --json assets --jq '.assets[].name' 2>/dev/null || true)"
           grep -qx "${REPO_NAME}.db.tar.zst" <<<"${names}"; }

echo "==> Current repository database (${CHANNEL})"
if [[ "${CHANNEL}" == beta ]] && ! has_db "${BETA_TAG}"; then
  echo "no Beta database yet: it starts as a copy of Stable"
  gh release view "${BETA_TAG}" -R "${GH_REPO}" >/dev/null 2>&1 \
    || gh release create "${BETA_TAG}" -R "${GH_REPO}" --title "Beta repository (x86_64)" \
         --notes "The database that ChoutesOS reads on the Beta update channel. Its package files are in the repo-x86_64 release."
  get_db "${TAG}" "${OUT}"
else
  get_db "${DB_TAG}" "${OUT}"
fi
other="${WORK}/other"
if has_db "${OTHER_TAG}"; then
  get_db "${OTHER_TAG}" "${other}"
else
  other=""
fi

# Promoted packages: the files that Beta lists, as signed when they were published to Beta.
promoted=()
for n in "${promote[@]}"; do
  [[ -n "${other}" ]] || die "there is no Beta database to promote from"
  f="$(file_of "${other}/${REPO_NAME}.db.tar.zst" "${n}")"
  [[ -n "${f}" ]] || die "${n} is not in the Beta repository"
  ( cd "${OUT}" && gh release download "${TAG}" -R "${GH_REPO}" -p "${f}" -p "${f}.sig" ) || die "${f} cannot be downloaded"
  gpg --batch --verify "${OUT}/${f}.sig" "${OUT}/${f}" 2>/dev/null || die "${f} is not signed by the Choutes Project key"
  built+=("${OUT}/${f}"); names+=("${n}"); promoted+=("${OUT}/${f}")
  echo "promote ${f}"
done
entries="$(bsdtar -tf "${OUT}/${REPO_NAME}.db.tar.zst")"
old=()
for p in "${built[@]}"; do
  b="$(basename "${p}")"
  if grep -q "^$(stem "${b}")/" <<<"${entries}"; then
    die "${b} is already published; a published file is never replaced"
  fi
done
for n in "${names[@]}"; do
  f="$(file_of "${OUT}/${REPO_NAME}.db.tar.zst" "${n}")"
  [[ -n "${f}" ]] && old+=("${f}")
done
gone=()
for n in "${remove[@]}"; do
  for a in "${names[@]}"; do [[ "${a}" != "${n}" ]] || die "${n} is both added and removed"; done
  f="$(file_of "${OUT}/${REPO_NAME}.db.tar.zst" "${n}")"
  [[ -n "${f}" ]] || die "${n} is not in the repository"
  gone+=("${f}")
done

echo "==> Signing and adding to the database"
is_promoted() { local q; for q in "${promoted[@]}"; do [[ "${q}" == "$1" ]] && return 0; done; return 1; }
for p in "${built[@]}"; do is_promoted "${p}" || sign "${p}"; done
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
  grep -q "^$(stem "${b}")/" <<<"${entries}" || die "${b} is not in the new database"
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

echo "==> Publishing to ${GH_REPO} (database in release ${DB_TAG})"
# Packages first and the database last, so that the database never points to missing files.
for p in "${built[@]}"; do
  is_promoted "${p}" && continue      # already in the release, as Beta published it
  gh release upload "${TAG}" -R "${GH_REPO}" "${p}" "${p}.sig"
  echo "uploaded $(basename "${p}")"
done
gh release upload "${DB_TAG}" -R "${GH_REPO}" --clobber \
  "${OUT}/${REPO_NAME}.db" "${OUT}/${REPO_NAME}.db.sig" "${OUT}/${REPO_NAME}.db.tar.zst" "${OUT}/${REPO_NAME}.db.tar.zst.sig" \
  "${OUT}/${REPO_NAME}.files" "${OUT}/${REPO_NAME}.files.sig" "${OUT}/${REPO_NAME}.files.tar.zst" "${OUT}/${REPO_NAME}.files.tar.zst.sig"
gh release upload "${DB_TAG}" -R "${GH_REPO}" --clobber "${OUT}/${REPO_NAME}-notes.json" \
  "${OUT}/${REPO_NAME}-index.json" "${OUT}/${REPO_NAME}-files.json"
# A file leaves the release only when the other channel does not list it either.
other_entries=""; [[ -z "${other}" ]] || other_entries="$(bsdtar -tf "${other}/${REPO_NAME}.db.tar.zst")"
in_other() { grep -q "^$(stem "$1")/" <<<"${other_entries}"; }
for f in "${gone[@]}"; do
  in_other "${f}" && { echo "kept (the other channel lists it): ${f}"; continue; }
  echo "removing from the repository: ${f}"
  gh release delete-asset "${TAG}" "${f}" -R "${GH_REPO}" --yes || true
  gh release delete-asset "${TAG}" "${f}.sig" -R "${GH_REPO}" --yes || true
done
for f in "${old[@]}"; do
  in_other "${f}" && { echo "kept (the other channel lists it): ${f}"; continue; }
  echo "removing the previous version: ${f}"
  gh release delete-asset "${TAG}" "${f}" -R "${GH_REPO}" --yes || true
  gh release delete-asset "${TAG}" "${f}.sig" -R "${GH_REPO}" --yes || true
done

echo "==> Checking what pacman downloads"
check="${WORK}/check"; mkdir -p "${check}"
curl -fsSL -o "${check}/${REPO_NAME}.db" "https://github.com/${GH_REPO}/releases/download/${DB_TAG}/${REPO_NAME}.db"
curl -fsSL -o "${check}/${REPO_NAME}.db.sig" "https://github.com/${GH_REPO}/releases/download/${DB_TAG}/${REPO_NAME}.db.sig"
gpg --batch --verify "${check}/${REPO_NAME}.db.sig" "${check}/${REPO_NAME}.db" 2>/dev/null || die "the published database is not signed correctly"
entries="$(bsdtar -tf "${check}/${REPO_NAME}.db")"
for p in "${built[@]}"; do
  b="$(basename "${p}")"
  grep -q "^$(stem "${b}")/" <<<"${entries}" || die "the published database has no ${b}"
  curl -fsSL -o "${check}/${b}" "https://github.com/${GH_REPO}/releases/download/${TAG}/${b}" || die "${b} cannot be downloaded"
  curl -fsSL -o "${check}/${b}.sig" "https://github.com/${GH_REPO}/releases/download/${TAG}/${b}.sig" || die "${b}.sig cannot be downloaded"
  gpg --batch --verify "${check}/${b}.sig" "${check}/${b}" 2>/dev/null || die "${b} as downloaded is not signed correctly"
  echo "published: ${b}"
done
for n in "${remove[@]}"; do
  ! grep -q "^${n}-[^-/]*-[^-/]*/" <<<"${entries}" || die "the published database still has ${n}"
done
(cd "${OUT}" && sha256sum "${REPO_NAME}.db.tar.zst" "${REPO_NAME}.files.tar.zst")
echo "PUBLISHED OK (${CHANNEL})"
