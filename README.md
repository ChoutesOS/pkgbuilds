# choutes-pkgs

The sources of the ChoutesOS packages: one `PKGBUILD` per package, and the scripts that build, sign, and
publish them to the [packages](https://github.com/ChoutesOS/packages) repository
([packages.choutes.com](https://packages.choutes.com)). This repository is private.

## Layout

| Path | Contents |
| --- | --- |
| `packages/` | One folder per package, each with a `PKGBUILD` |
| `scripts/release.sh` | Builds, signs, and optionally publishes the repository |
| `scripts/build-deps.sh` | Prints the build dependencies |
| `notes.json` | What changed in each package, shown by the ChoutesOS apps |
| `.github/workflows/` | `publish.yml` (build, sign, publish, started by hand) and `test-build.yml` (test branch, no signing) |

## Packages

| Folder | Contents |
| --- | --- |
| `choutes-apps` | The ChoutesOS apps: Software, Driver Manager, Cleaner, Welcome, and their shared parts |
| `choutes-branding` | Logo, icons, and boot splash |
| `choutes-calamares-config` | The installer configuration, built from the [choutes-calamares-config](https://github.com/ChoutesOS/choutes-calamares-config) repository at a pinned commit |
| `choutes-first-start` | The first start: the account, the administrator password, and a check of the system files |
| `choutes-keyring` | The package signing keys for pacman |
| `choutes-plasma-theme` | The Dark and Light global themes: colours, Plasma style, icons, sounds, fonts, splash, login screen, and panel |
| `choutes-release` | The system identity and version (`os-release`), the mirror list, and its hook |
| `choutes-settings` | Kernel and gaming tuning, zram, I/O scheduler, ntsync, defaults, diagnostics, and the update helper |
| `choutes-wallpapers` | Wallpapers in 3840x2160 and 1920x1080, each in a light and a dark version |
| `plasma-setup` | The KDE first start wizard, built from the KDE release that matches the Plasma version (Arch Linux does not package it) |

## Building

Requirements: `base-devel`, `pacman-contrib`, the build dependencies, and a GPG key whose fingerprint is passed
in `GPG_FINGERPRINT`.

```sh
sudo pacman -S --needed $(scripts/build-deps.sh)
GPG_FINGERPRINT=<key fingerprint> scripts/release.sh
```

The repository is written to `out/x86_64/`. Packages are built for `x86_64` only.

## Publishing

From the maintainer's computer:

```sh
GPG_FINGERPRINT=<key fingerprint> scripts/release.sh --publish
```

Or on GitHub, without a computer:

```sh
gh workflow run publish.yml -R ChoutesOS/choutes-pkgs -f packages="choutes-apps choutes-settings"
```

The files go to the `repo-x86_64` release of [ChoutesOS/packages](https://github.com/ChoutesOS/packages).
Packages are uploaded before the database, and files that are no longer part of the repository are removed
afterwards. Version strings must not contain an epoch (`:`) or `+`, because GitHub changes those characters in
file names and the database would no longer match.

Private keys are never stored in this repository; the signing subkey is a repository secret.

## Help

Questions and bug reports: [Discord](https://discord.gg/nYdsKv7Fra). Contributing:
[contributing guide](https://github.com/ChoutesOS/.github/blob/main/CONTRIBUTING.md).

## License

GNU General Public License, version 3 or (at your option) any later version. See [LICENSE](LICENSE). The
ChoutesOS name, logo, and wallpapers are not covered by that license.

<sub>Developed by Choutes Project. ChoutesOS is not affiliated with Arch Linux.</sub>
