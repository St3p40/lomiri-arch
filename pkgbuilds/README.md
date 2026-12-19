# PKGBUILDs — Lomiri and UnityX for Arch Linux

> **⚠ UNSTABLE builds.** These PKGBUILDs describe how the binary packages in
> [`../lomiri/`](../lomiri) and [`../unityx/`](../unityx) are built. They are not production-grade Arch
> packages: upstream sources are development snapshots and dependency/license metadata is best-effort.

## Layout

- `lomiri/<pkg>/PKGBUILD` + `.SRCINFO` — 62 packages for the `[lomiri]` repository.
- `unityx/<pkg>/PKGBUILD` + `.SRCINFO` — 15 packages for the `[unityx]` repository (13 UnityX packages + `dee`, `libunity`).
- `*/arch-fixes.patch` (and `unityx/unity-control-center/ucc-goa.patch`) — local changes applied on top of the upstream/Debian source.
- `lomiri/lomiri-schemas/com.lomiri.keyboard.maliit.gschema.xml` — GSettings schema stub installed by `lomiri-schemas`.
- `lomiri/lomiri-session/` — local session files (`lomiri-session`, `lomiri-greeter-wrapper`, `lomiri.desktop`,
  `lomiri-default-background.png`, `LICENSE`).
- `unityx/unity-settings-daemon/usd.tar.gz`, `unityx/gsettings-ubuntu-schemas/gus.tar.gz`,
  `unityx/glewmx/glew-1.13.0.tgz` — vendored source snapshots (see [Provenance](#provenance-of-vendored-sources)).

Every package installs its license/copyright files into `/usr/share/licenses/<pkgname>/` (upstream
`COPYING`/`LICENSE*` from the extracted source, `debian/copyright` for Debian-built packages, or the AUR
package's own license files). `license=(...)` uses SPDX identifiers derived from `debian/copyright` /
upstream license files.

## Sources and local fixes

**Lomiri (Debian/Ubuntu source packages).** Each PKGBUILD downloads the original upstream tarball and the
Debian `debian.tar.xz` from `deb.debian.org` / `archive.ubuntu.com` with pinned SHA-256 sums, applies the
Debian patch series in `prepare()`, then applies `arch-fixes.patch` if present. Local fixes:

| Package | `arch-fixes.patch` contents |
|---|---|
| `ayatana-indicator-keyboard` | indicator service layout and software-keyboard detection tweaks matching the shipped package |
| `lomiri` | QML fixes: `PanelState` type conflicts (`property var` in Stage/ApplicationMenus), wizard pages (`10-welcome-update.qml`, `79-system-update.qml`) |
| `lomiri-content-hub` | skip `qmltypes` generation (Qt5 `qmlplugindump` fails during build on Arch) |
| `lomiri-download-manager` | do not build tests |
| `lomiri-location-service` | do not build tests |
| `lomiri-thumbnailer` | fix `tests/qml/CMakeLists.txt` quoting |
| `persistent-cache-cpp` | do not build tests |
| `qtmir` | fix assert when unminimizing; crop GTK client-side shadow margins in `MirSurfaceItem` (`mirsurfaceitem.cpp`); link Freetype/HarfBuzz for `qpa-mirserver` |

`repowerd` additionally relocates installed helper binaries and the systemd unit path from `/usr/sbin` to
`/usr/bin` in `package()`, because `filesystem` owns `/usr/sbin` as a symlink to `/usr/bin`.
`mir` also applies `cxxbridge1.patch` (links cxx-build's `libcxxbridge1.a` into the Rust library link groups);
its `build()` pre-builds the `wayland_rs` and `mir_platforms_evdev_rs` crates so that runtime library exists
before CMake configures. Packages without a patch build from the unmodified Debian source.

**AUR-derived packages** (`qt5-feedback`, `qt5-pim-git`, `qt5-systems`, `telepathy-farstream`,
`telepathy-qt-git`, `libayatana-common`, `lomiri-ui-toolkit`, `ofono`, `qt5-location`, `qt5-sensors`; UnityX: `dee`, `libunity`) keep
their AUR packaging, with the following hardening:
- git sources are pinned to explicit commits (`telepathy-qt-git` `04302908…`, `qt5-location` `81f560b…` +
  mapboxgl submodule `f277825…`, `qt5-pim-git` `f9a8f0fc…` with `0001-Patch-module-version.patch`,
  `qt5-feedback` `28ca6241…`; `qt5-systems` archive commit `e3332ee…`); VCS `sha*sums` are `SKIP`;
- `arch` restricted to `x86_64`; SPDX licenses; `qt5-sensors` checksum fixed to `SKIP`;
- `libayatana-common` switched from `md5sums` to `sha256sums`;
- `telepathy-qt-git` `depends` moved to top level and `provides`/`conflicts=('telepathy-qt5' 'telepathy-qt')`;
- `qt5-pim-git` provides/conflicts `qt5-pim` (already in AUR PKGBUILD);
- `dee` and `libunity` (UnityX dependencies not in the official repositories) come from AUR packaging for the
  `MercySimp/dee` and `MercySimp/libunity` releases; the AUR patches are vendored next to the PKGBUILD and
  listed in `source` with SHA-256 sums (LF line endings), applied with `patch -Np1`; `arch` is `x86_64` only,
  licenses are SPDX (`LGPL-3.0-or-later` + `GPL-3.0-or-later`) with license files installed, and both use
  `make -j"$(nproc)"`;
- `qt5-feedback` and `qt5-pim-git`: `qt5-tools` added to `makedepends`; `package()` removes generated
  `Qt5*_.cmake` plugin target files whose empty plugin names (`Qt5::`) make `find_package(Qt5Feedback)` /
  `Qt5Contacts` / `Qt5Organizer` / `Qt5Versit` fail in `hfd-service`, `lomiri-history-service` and
  `lomiri-telephony-service`.

They are built against this repository's Qt5 patches; do not mix with other AUR `qt5-pim`/`qt5-location`
AUR builds.

**`lomiri-session`** is a local integration package (files in `lomiri/lomiri-session/`, MIT license).
The previous dangling `/usr/share/backgrounds/lomiri-default-background.png -> ...22.04_LTS_Jammy_Jellyfish.png`
symlink was replaced with a real generated PNG (`lomiri-default-background.png`, 1920×1080).

**UnityX:**
- Git sources pinned to commits: `nux` (`a1cd0bd…`), `unityx` (`2642726…`), `plotinus` and `windowck-plugin`
  (subdirectories of the same `unityx` repo), `vala-panel-appmenu` (`6f06de7…`), `unityx-power-manager`
  (`1a65f48…`), all with `sha256sums=('SKIP')`.
- Upstream/Ubuntu archive tarballs: `unity-control-center`, `libtimezonemap`, `geonames`, `libsoup2`
  (libsoup 2.74.3 from download.gnome.org), checksums computed from the upstream files.
- `nux`: vendored `gcov.m4` and `ac_doxygen.m4` (needed by `autoreconf`, not present in the pinned source);
  configured with `--disable-gestures` (`libgeis` is not packaged) and builds/installs only
  `SUBDIRS="data NuxCore NuxGraphics Nux tools"` — example/test binaries are skipped because they reference
  gesture vtable methods compiled out when gestures are disabled. `package()` still installs
  `NuxGraphics/GestureEvent.h` (the header is guarded by `#ifdef NUX_GESTURES_SUPPORT` and UnityX includes it
  unconditionally). `boost` headers and `git` are in `makedepends`.
- `unityx`: `arch-fixes.patch` switches to `-std=gnu++17` (required by current Boost/GCC), removes the unused
  `libgeis` pkg-config lookup, adds missing `<algorithm>` / `<unordered_map>` includes, guards a null
  `FileManager` in `StorageLauncherIcon` and makes NemoFileManager the fallback in `FileManager.cpp`, and
  updates the `unityx` launcher/session script (session bus environment for SDDM, `GTK_THEME=Yaru-dark`,
  autostart/panel tweaks). Built with `-DCMAKE_POLICY_VERSION_MINIMUM=3.5` for CMake 4 and needs the `boost`
  headers in `makedepends`.
- `unity-control-center`: `ucc-goa.patch` adds a small synchronous shim (nested `GMainLoop`) for GNOME Online
  Accounts ≥ 3.46's asynchronous `goa_provider_add_account()` and passes the new `GtkWidget *` parent and extra
  `NULL` callback arguments to `goa_provider_show_account()`, setting preseed data before the call;
  `prepare()` also includes `<glib/gstdio.h>` for `g_access()` and replaces the removed
  `GTK_CELL_RENDERER_ACCEL_MODE_MODIFIER_TAP` enum with `..._OTHER`; configured with `--disable-fcitx` and
  `-Wno-error=incompatible-pointer-types -Wno-error=implicit-function-declaration -Wno-error=int-conversion`
  for legacy C code. Depends include `gnome-online-accounts` and `iso-codes`.
- `unity-settings-daemon`: `--disable-fcitx`, `xf86-input-wacom` in `makedepends` (for `xorg-wacom.pc`), and
  disables an `act_user_set_input_sources()` call missing from current accountsservice;
  `unityx-power-manager`: `--disable-nls` and `--sbindir=/usr/bin`, with `mate-common`, `yelp-tools` and
  `libxml2` in `makedepends`; `plotinus`, `geonames`, `unityx`: CMake 4 policy minimum `3.5`;
  `windowck-plugin`: `xfce4-dev-tools` in `makedepends` (its `autogen.sh` uses `xdt-autogen`).
- `repowerd` and `unityx-power-manager`: Arch ships `/usr/sbin` as a symlink to `/usr/bin`, so packages must not
  contain a real `/usr/sbin` directory entry (it conflicts with `filesystem` in a clean container/chroot).
  `repowerd` moves its installed helpers to `/usr/bin` and rewrites the systemd unit path; `unityx-power-manager`
  installs/compiles the backlight helper under `/usr/bin` (policy and binary paths follow `--sbindir`).

### Provenance of vendored sources

| File | What it is | SHA-256 | How to regenerate |
|---|---|---|---|
| `unityx/unity-settings-daemon/usd.tar.gz` | snapshot of `unity-settings-daemon` 26.10.2 (Ubuntu/Launchpad trunk packaging, top dir `unity-settings-daemon/`); no stable public release tarball URL found | `df93cf6534ac3efd7d3c2777ffae9caef11bc18bcf36dad8f0d8e8565af1de8d` | `git clone https://code.launchpad.net/~unity-settings-daemon-team/unity-settings-daemon/trunk unity-settings-daemon && tar -czf usd.tar.gz unity-settings-daemon` (or from the build tree `tar -czf usd.tar.gz unity-settings-daemon`) |
| `unityx/gsettings-ubuntu-schemas/gus.tar.gz` | snapshot of `gsettings-ubuntu-schemas` (Ubuntu source; flat archive with top-level files) | `a4a1c328f73e82b5ef69293c7e051fb37c25184cc5cb52e7b7a96f5a9de5b3fc` | from Ubuntu source package / Launchpad `~ubuntu-desktop` bzr; repack with `tar -czf gus.tar.gz -C <src> .` |
| `unityx/glewmx/glew-1.13.0.tgz` | GLEW 1.13.0 upstream release tarball (`glew-1.13.0/`, used for `libGLEWmx`) | `aa25dc48ed84b0b64b8d41cdd42c8f40f149c37fa2ffa39cd97f42c78d128bc7` | download GLEW 1.13.0 source tarball from glew.sourceforge.net / nigels-com/glew (release 1.13.0) |

## Building

Recommended (reproducible) path: GitHub Actions workflow `.github/workflows/build.yml` builds every package
inside `archlinux:base-devel` using `scripts/build-all.sh` (dependency order computed from `.SRCINFO`), with
all official dependencies installed from `scripts/repo-deps.py` and `makepkg` dependency checks enabled, then
runs `namcap`, regenerates the repo databases (`scripts/make-db.sh`) and signs them when `GPG_PRIVATE_KEY` is
configured. The workflow imports `lomiri-arch.gpg` into the container keyring and uses
`SigLevel = Required DatabaseOptional TrustAll` for the checked-out local file repositories so it verifies the
existing package/database signatures before installing them.

Local build:

```bash
# 1. Add the repositories (and the signing key) as described in ../README.md, then:
sudo pacman -Sy
sudo pacman -S --needed base-devel
# install official depends/makedepends declared in pkgbuilds:
sudo pacman -S --needed $(python scripts/repo-deps.py pkgbuilds)
sudo pacman -S --needed vala gobject-introspection gtk-doc intltool gnome-common doxygen qt5-tools \
  python-lxml python-dbus python-gobject
# install current repository packages so build dependencies / Qt5 / Lomiri libs are present:
sudo pacman -S --needed $(pacman -Slq lomiri) $(pacman -Slq unityx)

# 2. build everything in dependency order into ./built (makepkg checks depends/makedepends)
scripts/build-all.sh built

# 3. optional: rebuild a single package (dependencies must be installed)
cd pkgbuilds/lomiri/lomiri-api && makepkg -f --noconfirm
```

Notes / current limitations:
- `scripts/build-all.sh` runs `makepkg` normally (dependency checks enabled) by default; it computes build order
  from `depends` + `makedepends` in `.SRCINFO` (version constraints stripped, repository `provides` resolved).
  It uses a temporary copy of `/etc/makepkg.conf` with `debug` disabled and never leaves `*-debug-*` packages
  in the output directory (Arch's current default `makepkg.conf` enables debug packages, which are not part of
  the repositories). For a quick local rebuild in an already prepared environment set `MAKEPKG_NODEPS=1`.
  `depends` fields for the Debian-built packages were derived from ELF `NEEDED` entries of the built packages;
  makedepends combine those with the build tools. QML/data/D-Bus/service dependencies may still be incomplete —
  use `namcap` output to adjust. (Mapping Debian `Depends:` to Arch package names was not automated.)
- `license=(...)` was extracted from `debian/copyright` for the 52 Debian-built packages and set manually for
  AUR/UnityX packages; verify before redistribution.
- Missing build dependencies exposed by clean-container builds were added to `makedepends`/`depends` (`boost`
  headers for Boost-using Lomiri/UnityX packages, `glm`, `rust` and `python-pillow` for `mir`/`qtmir`,
  `nlohmann-json` for `biometryd`, `xorg-xwayland` for `lomiri`, `systemd` for `lomiri-history-service`, plus
  the UnityX/`qt5-feedback` entries above); the binary packages were rebuilt against the updated PKGBUILDs.
- Current binaries in `../lomiri` / `../unityx`: **77/77** rebuilt with `makepkg` — all 62 Lomiri and all 15
  UnityX packages (`dee`/`libunity` added as dependencies of UnityX; `unityx`/`nux`/`unity-control-center`
  fixed for current GCC/Boost/CMake 4, GNOME Online Accounts 3.58 and missing headers/enum values). All packages
  and both databases are GPG-signed and verified with the published `lomiri-arch.gpg`. The GitHub Actions
  workflow builds everything in a clean `archlinux:base-devel` container, runs `namcap`, regenerates and (when
  secrets are set) signs the databases.
- `makepkg --printsrcinfo > .SRCINFO` was run for all 77 packages (`.SRCINFO` files are committed).

## Signing the repository

The repository uses a detached GPG signature scheme. Key management helper scripts:

```bash
# create a signing key (private key stays in ~/.gnupg) and export public key to lomiri-arch.gpg
scripts/init-signing-key.sh "Name" "email@example.com"

# sign all packages + database after copying built packages into lomiri/ or unityx/
GPGKEY=<fingerprint> scripts/sign-repo.sh lomiri
GPGKEY=<fingerprint> scripts/sign-repo.sh unityx
```

For CI, configure repository secrets `GPG_PRIVATE_KEY` (armored private key) and `GPG_PASSPHRASE` (if the key
has a passphrase; optional variable `GPGKEY` = fingerprint). **Never commit a private key.** In this repository
the published key is `lomiri-arch.gpg`; clients import it with `pacman-key --add` / `--lsign-key` as shown in the
top-level README.

## Publishing a rebuilt package to the GitHub Pages repo

```bash
cp /path/to/<pkg>-<ver>-<rel>-x86_64.pkg.tar.zst lomiri/      # or unityx/
GPGKEY=<fpr> scripts/sign-repo.sh lomiri                     # signs packages + DB (or scripts/make-db.sh for unsigned DB)
git add -A && git commit -m "Update lomiri packages" && git push
```

A manual `workflow_dispatch` on `main` with `deploy=true` does the same automatically, but only when
`GPG_PRIVATE_KEY` is configured; on any other ref or without the secret the deploy step fails by design.
GitHub Pages redeploys within a minute.
