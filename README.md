# UNSTABLE — Lomiri / UnityX pacman repositories for Arch Linux

> **⚠ UNSTABLE builds — not production-ready.** These packages are built from development /
> unstable snapshots (Debian/Ubuntu source packages, upstream Git commits, vendored snapshots).
> Things may break after an update; read [Known issues](#known-issues) and [Rollback](#removing-or-rolling-back) first.
> Use at your own risk.

Static pacman repositories hosted with GitHub Pages (custom domain `st3p40.win`; `st3p40.github.io`
redirects there).

- **Lomiri** (UBports Lomiri desktop; Mir 2.28.0, qtmir 0.8.0, lomiri 0.6.2, Ayatana indicators, Suru icons…): `lomiri/` — 62 packages.
- **UnityX** (Unity 7 continuation: nux, unityx, unity-settings-manager, unity-control-center…): `unityx/` — 15 packages (13 UnityX packages + `dee` and `libunity` dependencies).

## Repository layout

- `lomiri/` — pacman database (`lomiri.db`, `lomiri.db.tar.gz`, `lomiri.files*`, signatures) and `*.pkg.tar.zst` packages.
- `unityx/` — the same for UnityX.
- `pkgbuilds/lomiri/<pkg>/PKGBUILD` (62) and `pkgbuilds/unityx/<pkg>/PKGBUILD` (15) — sources, checksums,
  Debian patch application, local `arch-fixes.patch`, `.SRCINFO` for every package, plus vendored source
  snapshots where no stable URL exists. See [`pkgbuilds/README.md`](pkgbuilds/README.md).
- `scripts/build-all.sh` — dependency-ordered `makepkg` build of all 77 packages (topological order over `depends` + `makedepends`).
- `scripts/sign-repo.sh`, `scripts/make-db.sh`, `scripts/init-signing-key.sh`, `scripts/repo-deps.py` — GPG signing, database generation and build-dependency resolution.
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

> The `[unityx]` repository additionally ships `dee` and `libunity` (UnityX dependencies not available in the
> official repositories), built from the same AUR packaging lineage with hardened metadata and vendored patches.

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
- Build environment: the binary packages in this revision were rebuilt on Arch Linux with `makepkg` in a
  prepared host (all `depends`/`makedepends` and the previous repository packages installed; local quick
  rebuilds may pass `--nodeps` only after that preparation). The GitHub Actions workflow is the reproducible
  reference path: it runs in a clean `archlinux:base-devel` container, installs every official dependency listed
  by `scripts/repo-deps.py` plus the current repository packages, then runs `makepkg` in dependency order with
  dependency checks enabled (no `--nodeps`).
- **UnityX compatibility fixes:** `nux` is built with `--disable-gestures` (no packaged `libgeis`) and only the
  library/tools subdirectories (examples/tests are skipped because gesture vtable methods are compiled out);
  `unityx` carries `arch-fixes.patch` (C++17 for current GCC/Boost, no `libgeis` pkg-config requirement, missing
  headers, launcher/session script fixes) and is configured with `CMAKE_POLICY_VERSION_MINIMUM=3.5` for CMake 4;
  `unity-control-center` carries `ucc-goa.patch` (compatibility shim for GNOME Online Accounts ≥ 3.46 async
  account dialogs), a `<glib/gstdio.h>` include, a removed GTK accel-mode enum workaround, `--disable-fcitx`, and
  relaxes three legacy C warnings from errors; `unity-settings-daemon` uses `--disable-fcitx` and drops an
  accountsservice call not present in current releases; `unityx-power-manager` is built with `--disable-nls`
  and `--sbindir=/usr/bin`. `repowerd` and `unityx-power-manager` install their helper binaries in `/usr/bin`
  (updating service/policy paths) instead of shipping a `/usr/sbin` directory entry, which conflicts with the
  `/usr/sbin -> /usr/bin` symlink owned by the `filesystem` package in a clean container/chroot. `qt5-feedback`
  and `qt5-pim-git` drop broken generated plugin CMake files (`Qt5Feedback_.cmake`, `Qt5Contacts_.cmake`,
  `Qt5Organizer_.cmake`, `Qt5Versit_.cmake`; empty plugin targets) that broke `find_package()` in
  `hfd-service`, `lomiri-history-service` and `lomiri-telephony-service`; `nux` installs
  `NuxGraphics/GestureEvent.h` (guarded by `NUX_GESTURES_SUPPORT`) even with gestures disabled so UnityX
  compiles against it. Missing build dependencies were added for the `boost` headers, `glm`, `rust`,
  `python-pillow`, `nlohmann-json`, `xorg-xwayland`, `systemd`, `qt5-tools`, `xf86-input-wacom`,
  `gnome-online-accounts`/`iso-codes`, `mate-common`/`yelp-tools`/`libxml2` and `xfce4-dev-tools`. `mir` carries
  `cxxbridge1.patch` and pre-builds its Rust crates so cxx-build's `libcxxbridge1.a` is linked (fixes undefined
  `cxxbridge1` symbols with current Rust/cxx).
- **Build status of this revision:** **77/77 packages rebuilt with `makepkg`** — all 62 Lomiri packages and all
  15 UnityX packages (`dee` and `libunity` are new dependencies; `nux`, `unityx` and `unity-control-center`
  were fixed for current GCC/Boost/CMake 4 and for GNOME Online Accounts 3.58). Packages carry `.BUILDINFO`,
  `%DEPENDS%`, SPDX licenses and `/usr/share/licenses/`; all packages and both databases are GPG-signed.
  `namcap` findings are collected as a CI artifact rather than gating the build.

## Updating

Pushing changes to `pkgbuilds/**`, `scripts/**` or the workflow (on `main` or a `fix/**` branch) runs GitHub
Actions: it builds all packages in `archlinux:base-devel` in dependency order, generates `namcap` reports,
rebuilds the databases with `scripts/make-db.sh` (one `repo-add` invocation), signs packages and databases when
`GPG_PRIVATE_KEY` is configured (see below), and uploads the Pages tree and `namcap` report as artifacts.
Automatic pushes never deploy. A manual `workflow_dispatch` run on `main` with **deploy = true** commits the
freshly built and signed `lomiri/` and `unityx/` trees back to `main`; GitHub Pages redeploys automatically in
~1 minute. The deploy step refuses to run on any other ref or without `GPG_PRIVATE_KEY`.

To rebuild and publish locally: run `scripts/build-all.sh built`, copy `built/lomiri/*.pkg.tar.zst` and
`built/unityx/*.pkg.tar.zst` into the repository directories, then run `scripts/sign-repo.sh lomiri` and
`scripts/sign-repo.sh unityx` with `GPGKEY` set (signs packages, regenerates the databases via
`scripts/make-db.sh` — real `.db`/`.files` copies, no `.old` files/symlinks left — and signs both
`<repo>.db` and `<repo>.db.tar.gz`). Without signing keys use `scripts/make-db.sh` to regenerate the databases.

### Signing

- Public key: `lomiri-arch.gpg` (fingerprint `AD145767DCB11380A55A13EB2CD6BCFC95770FA9`).
- Packages and databases are signed with a detached GPG signature (`*.pkg.tar.zst.sig`, `lomiri.db.sig`, `lomiri.db.tar.gz.sig`).
- The **private key is never committed**. Locally it lives in the builder's `~/.gnupg`; for CI, add repository
  secrets `GPG_PRIVATE_KEY` (ASCII-armored private key) and `GPG_PASSPHRASE` (if the key has a passphrase), and
  optionally variable `GPGKEY` (the expected fingerprint). Without the secret the workflow builds and uploads an
  unsigned artifact (unsigned databases, no `.sig` files); signed deployment is refused.
- `scripts/sign-repo.sh <dir>` signs every package, regenerates the database via `scripts/make-db.sh` (`repo-add`
  once, with real `.db`/`.files` copies) and signs `lomiri.db`/`lomiri.db.tar.gz` (same for `unityx`). To
  create/replace a signing key: `scripts/init-signing-key.sh "Name" "email"`; keep the private key and passphrase
  out of the repository.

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
