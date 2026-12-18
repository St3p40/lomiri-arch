# PKGBUILDs — Lomiri and UnityX for Arch Linux

> **⚠ UNSTABLE builds.** These PKGBUILDs are provided so the binary packages in
> [`../lomiri/`](../lomiri) and [`../unityx/`](../unityx) are not just opaque blobs: you can inspect
> how they were built and rebuild them yourself. They are **not** production-grade Arch packages —
> dependencies/licenses are best-effort and upstream sources are development snapshots.

## Layout

- `lomiri/<pkg>/PKGBUILD` — 62 packages from the `[lomiri]` repository.
- `unityx/<pkg>/PKGBUILD` — 13 packages from the `[unityx]` repository.
- `*/arch-fixes.patch` — local source changes applied on top of the upstream/Debian source.
- `lomiri/lomiri-schemas/com.lomiri.keyboard.maliit.gschema.xml` — minimal GSettings schema stub
  installed by `lomiri-schemas`.
- `lomiri/lomiri-session/` — local session files (`lomiri-session`, `lomiri-greeter-wrapper`,
  `lomiri.desktop`) for this Arch integration.
- `unityx/unity-settings-daemon/usd.tar.gz`, `unityx/gsettings-ubuntu-schemas/gus.tar.gz`,
  `unityx/glewmx/glew-1.13.0.tgz` — vendored source snapshots (no stable public URL found).

## Where the sources come from

**Lomiri (Debian/Ubuntu source packages).** Most `lomiri/` PKGBUILDs fetch the original upstream
tarball plus the Debian `debian.tar.xz` from `deb.debian.org`/`archive.ubuntu.com`, apply the Debian
patch series in `prepare()`, and then apply `arch-fixes.patch` if present. The local fixes are:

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

Packages without a patch build from the unmodified Debian source tree.

**AUR packages copied as-is** (built with `yay`/`makepkg`, sources in `/tmp/aurbuild` or
`~/.cache/yay` on the build machine):
`telepathy-qt-git`, `telepathy-farstream`, `qt5-systems`, `qt5-feedback`, `qt5-pim-git`,
`libayatana-common`, `ofono`, `qt5-location`, `qt5-sensors`, `lomiri-ui-toolkit` (1.3.5903, Qt5).

**Local packages:** `lomiri-session` — files under `lomiri/lomiri-session/`.

**UnityX:**
- Git sources pinned to a commit: `nux` (`a1cd0bd`), `unityx` (`2642726`), `plotinus` and
  `windowck-plugin` (subdirectories of the `unityx` repo), `vala-panel-appmenu` (`6f06de7`),
  `unityx-power-manager` (`1a65f48`) — all from the `ubuntu-remixes/ubuntu-unity-archive/unity-x`
  GitLab group or `rilian-la-te/vala-panel-appmenu`.
- Upstream/Ubuntu archive tarballs: `unity-control-center`, `libtimezonemap`, `geonames`,
  `libsoup2` (libsoup 2.74.3 from download.gnome.org).
- Vendored snapshots: `unity-settings-daemon`, `gsettings-ubuntu-schemas`, `glewmx` (GLEW 1.13).

## Building

Build prerequisites: `base-devel` (`pacman -S --needed base-devel`) and the runtime/build
dependencies. The `depends`/`makedepends` fields were generated from the ELF `NEEDED` entries of the
built packages and are a best-effort guide — if `makepkg` reports a missing dependency or header,
install the matching Arch package (official repos or the `[lomiri]`/`[unityx]` repos).

Easiest path: install the dependency stack from the binary repos first, then rebuild any package:

```bash
# 1. add [lomiri] and [unityx] to /etc/pacman.conf (see top-level README) and sync
sudo pacman -Sy
sudo pacman -S --needed base-devel

# 2. build one package (from the root of this repository)
cd pkgbuilds/lomiri/lomiri-api
makepkg -si            # or: makepkg -f --nodeps

# 3. rebuild the whole Lomiri stack (deps already installed from repo)
for d in pkgbuilds/lomiri/*/; do (cd "$d" && makepkg -si --noconfirm) || break; done
```

Notes:
- PKGBUILDs are `arch=('x86_64')`, `pkgrel=1`; `license=('custom')` is a placeholder — check the
  `debian/copyright` or upstream `LICENSE` files in the extracted sources.
- Debian patches are applied literally from `debian/patches/series` (lines generated in
  `prepare()`); the `arch-fixes.patch` files are plain unified diffs applied with `patch -p1`.
- Qt5 modules installed to `/usr/lib/qt5` are moved to `/usr/lib/qt` in `package()` (Arch layout).
- `lomiri-ui-toolkit` and the other AUR packages keep their original AUR PKGBUILDs (see comments at
  the top of each file for maintainers/sources).
- `lomiri-api` was verified to build with this layout and produces the same file list as the binary
  in `../lomiri/`; other PKGBUILDs were syntax-checked and generated from the same build trees, but
  a clean-chroot rebuild of every package has not been run.

## Publishing a rebuilt package to this repository

```bash
cd lomiri-arch
cp /path/to/rebuilt/<pkg>-<ver>-<rel>-x86_64.pkg.tar.zst lomiri/     # or unityx/
repo-add lomiri/lomiri.db.tar.gz lomiri/*.pkg.tar.zst
cp -f lomiri/lomiri.db.tar.gz lomiri/lomiri.db
cp -f lomiri/lomiri.files.tar.gz lomiri/lomiri.files
rm -f lomiri/*.old
git add -A && git commit -m "Update lomiri packages" && git push
```

GitHub Pages redeploys automatically within a minute.
