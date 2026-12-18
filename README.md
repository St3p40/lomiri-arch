# UNSTABLE — Lomiri / UnityX pacman repositories for Arch Linux

> **⚠ UNSTABLE builds — not production-ready.** These packages are built from development /
> unstable snapshots (Debian/Ubuntu source packages, upstream Git commits, vendored snapshots).
> Things may break after an update; read [Known issues](#known-issues) and [Rollback](#removing-or-rolling-back) first.
> Use at your own risk.

Static pacman repositories hosted with GitHub Pages (custom domain `st3p40.win`; `st3p40.github.io`
redirects there).

- **Lomiri** (UBports Lomiri desktop; Mir 2.28.0, qtmir 0.8.0, lomiri 0.6.2, Ayatana indicators, Suru icons…): `lomiri/` — 62 packages.
- **UnityX** (Unity 7 continuation: nux, unityx, unity-settings-manager, unity-control-center…): `unityx/` — 13 packages.

## Repository layout

- `lomiri/` — pacman database (`lomiri.db`, `lomiri.db.tar.gz`, `lomiri.files*`, signatures) and `*.pkg.tar.zst` packages.
- `unityx/` — the same for UnityX.
- `pkgbuilds/lomiri/<pkg>/PKGBUILD` (62) and `pkgbuilds/unityx/<pkg>/PKGBUILD` (13) — sources, checksums,
  Debian patch application, local `arch-fixes.patch`, `.SRCINFO` for every package, plus vendored source
  snapshots where no stable URL exists. See [`pkgbuilds/README.md`](pkgbuilds/README.md).
- `scripts/build-all.sh` — dependency-ordered `makepkg` build of all 75 packages.
- `scripts/sign-repo.sh`, `scripts/init-signing-key.sh` — detached GPG signing of packages/database.
- `.github/workflows/build.yml` — GitHub Actions: builds everything in `archlinux:base-devel`, runs `namcap`,
  regenerates databases, optionally signs and publishes to this repository.
- `lomiri-arch.gpg` — public signing key (fingerprint `AD145767DCB11380A55A13EB2CD6BCFC95770FA9`).
- `index.html` — GitHub Pages landing page, `.nojekyll`, `LICENSE` (MIT for the packaging scripts/docs).

## Setup (signed repository)

Import the repository key once:

```bash
curl -O https://st3p40.win/lomiri-arch/lomiri-arch.gpg
sudo pacman-key --add lomiri-arch.gpg
sudo pacman-key --lsign-key AD145767DCB11380A55A13EB2CD6BCFC95770FA9
```

Add to `/etc/pacman.conf` **below** the official repositories:

```ini
[lomiri]
SigLevel = Required DatabaseOptional
Server = https://st3p40.win/lomiri-arch/lomiri

[unityx]
SigLevel = Required DatabaseOptional
Server = https://st3p40.win/lomiri-arch/unityx
```

`Required DatabaseOptional` requires valid package signatures (`.sig` files are published next to every
package) and accepts signed/unsigned databases; the current databases are signed as well.

> **If the key is not imported yet / you use an older unsigned snapshot**, pacman will refuse the
> repository. The temporary fallback is `SigLevel = Optional TrustAll` (no signature verification at all —
> avoid if you can; import the key above instead).
> Repositories must stay ordered after `core`/`extra`/`multilib` so official packages win unless explicitly overridden.

Then:

```bash
sudo pacman -Sy
sudo pacman -S --needed base-devel
sudo pacman -S --needed $(pacman -Slq lomiri)   # whole Lomiri stack
sudo pacman -S --needed $(pacman -Slq unityx)   # whole UnityX stack
```

Installing individual packages (`sudo pacman -S qtmir`, `sudo pacman -S unityx`) also pulls their
dependencies: the rebuilt packages carry `%DEPENDS%` in `.PKGINFO` matching their PKGBUILDs.

> **Conflicts:** the repositories ship AUR-style `qt5-location`, `qt5-sensors`, `qt5-systems`,
> `qt5-feedback`, `qt5-pim-git`, `lomiri-ui-toolkit`, `ofono`, `libayatana-common`, `telepathy-qt-git`,
> `telepathy-farstream`. Do not enable an AUR/third-party repo that provides the same names at the same time
> (e.g. separate `qt5-pim`/`qt5-pim-git` or another `lomiri-ui-toolkit` build). They are built against each other;
> mixing variants (e.g. official/AUR `qt5-pim` with `qt5-pim-git`) can break QML imports.

## Requirements for the Lomiri session

- Arch Linux `x86_64`, SDDM (or another Wayland-capable display manager); select the **Lomiri** Wayland session.
- A running systemd user session (`lomiri-session` starts `lomiri-indicators.target` via `systemctl --user`).
- Intel/AMD GPU with working Mesa (the NUC reference machine uses Intel Iris 540, `gbm-kms`).
- User in usual desktop groups (`video`, `input`, `render` as applicable) and a working `XDG_RUNTIME_DIR` (`/run/user/$UID`).
- `lomiri-session` installs a real `lomiri-default-background.png` (no dangling Jammy symlink any more) and
  `/usr/share/wayland-sessions/lomiri.desktop`.

## Known issues

- **Everything is UNSTABLE** — dev snapshots; expect regressions.
- **Graphics tablets do not work inside Lomiri/Mir.** Mir 2.28's `evdev-rs` input backend ignores libinput
  tablet events (`TODO: Handle tablet events`) and does not implement Wayland `zwp_tablet_manager_v2`.
  Krita (Qt6/Wayland) and XWayland apps receive no pen input. Workaround: use an X11 session for drawing
  (e.g. a minimal `Krita (X11, tablet)` SDDM session with `xfwm4` + Krita), where libinput exposes the
  tablet with pressure/tilt. This is a Mir/Lomiri limitation, not a driver bug.
- **Mir is pinned to 2.28.0**: qtmir 0.8.0 uses prompt-session APIs removed in Mir 2.29+.
- `maliit-keyboard` is not packaged; only a minimal GSettings schema stub is installed by `lomiri-schemas`.
- Missing assets such as `/home/<user>/.face` produce harmless icon warnings.
- Build environment: packages were rebuilt with `makepkg` in a normal Arch host (all dependencies installed,
  `--nodeps`); the GitHub Actions workflow uses a clean `archlinux:base-devel` container and is the
  reproducible reference path (see below).
- **Build status of this revision (2026-12-18):** 51 of 62 Lomiri packages rebuilt with `makepkg`
  (`.BUILDINFO`, `%DEPENDS%`, SPDX licenses, `/usr/share/licenses/`), including `lomiri`, `qtmir` dependencies
  and `lomiri-session` (new wallpaper). Remaining **old-format binaries** (no `.BUILDINFO`, limited metadata):
  `mir` (rebuild failed: `libinput_device.cpp:585: error: enumeration value 'LIBINPUT_CONFIG_SCROLL_CIRCULAR' not handled in switch [-Werror=switch]`),
  `qt5-location`, `qt5-pim-git`, `qt5-sensors`, `qt5-systems`, `qtmir`, `repowerd`, `suru-icon-theme`,
  `telepathy-farstream`, `telepathy-qt-git`, `trust-store`, plus all 13 UnityX packages (build was stopped
  before they finished). Their PKGBUILDs/`.SRCINFO` are fixed and ready; run the GitHub Actions workflow to
  rebuild the rest. All 75 packages and both databases are GPG-signed anyway.

## Updating

Pushing changes to `pkgbuilds/**`, `scripts/**` or the workflow runs GitHub Actions:
it builds all packages in `archlinux:base-devel` in dependency order, generates `namcap` reports, rebuilds
the databases with `repo-add`, optionally signs with the repository key (see below) and uploads the result
as an artifact. A manual `workflow_dispatch` run with **deploy = true** commits the freshly built
`lomiri/` and `unityx/` trees back to `main`; GitHub Pages redeploys automatically in ~1 minute.

To rebuild and publish locally: run `scripts/build-all.sh built`, copy `built/lomiri/*.pkg.tar.zst` and
`built/unityx/*.pkg.tar.zst` into the repo directories, run `repo-add` (or `scripts/sign-repo.sh`), update
the DB copies (`lomiri.db`, `lomiri.files`, likewise for `unityx`), remove `*.old`, commit and push.

### Signing

- Public key: `lomiri-arch.gpg` (fingerprint `AD145767DCB11380A55A13EB2CD6BCFC95770FA9`).
- Packages and databases are signed with a detached GPG signature (`*.pkg.tar.zst.sig`, `lomiri.db.sig`, `lomiri.db.tar.gz.sig`).
- The **private key is never committed**. Locally it lives in the builder's `~/.gnupg`; for CI, add repository
  secrets `GPG_PRIVATE_KEY` (ASCII-armored private key) and `GPG_PASSPHRASE`, and optionally variable `GPGKEY`
  (fingerprint). Without the secret the workflow builds and uploads an unsigned artifact.
- To create/replace a signing key: `scripts/init-signing-key.sh "Name" "email"`, then `scripts/sign-repo.sh <dir>`
  with `GPGKEY` set (see `pkgbuilds/README.md`).

## Removing or rolling back

```bash
# remove the stacks (or list them first with: pacman -Q | grep ...)
sudo pacman -Rns $(pacman -Slq lomiri) $(pacman -Slq unityx)
```

Then remove the `[lomiri]`/`[unityx]` blocks from `/etc/pacman.conf` and optionally
`sudo pacman-key --delete AD145767DCB11380A55A13EB2CD6BCFC95770FA9`.
Installed files can be restored/overwritten by re-installing official packages (`pacman -S <pkg>`), because
the repository intentionally only overrides packages listed in it; replace/rollback individual packages by
reinstalling the older `.pkg.tar.zst` from a previous commit of this repository with `sudo pacman -U <file>`.

## License

Packaging scripts and documentation in this repository: MIT (see `LICENSE`). Upstream software retains its
own licenses — every package installs its license/copyright texts into `/usr/share/licenses/<pkgname>/`.
