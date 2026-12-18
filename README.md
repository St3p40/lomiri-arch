# UNSTABLE — Lomiri / UnityX pacman repositories for Arch Linux

> **⚠ UNSTABLE builds.** These packages are built from development/unstable sources and are not
> production-ready. Expect breakage; use at your own risk.

Static pacman repositories hosted with GitHub Pages (custom domain `st3p40.win`; `st3p40.github.io`
redirects there):

- **Lomiri** (UBports Lomiri desktop, Mir 2.28, qtmir 0.8.0, lomiri 0.6.2, indicators, Suru icons, …):
  `https://st3p40.win/lomiri-arch/lomiri`
- **UnityX** (Unity 7 continuation: nux, unityx, unity-settings-daemon, …):
  `https://st3p40.win/lomiri-arch/unityx`

## Usage

Add to `/etc/pacman.conf`:

```ini
[lomiri]
SigLevel = Optional TrustAll
Server = https://st3p40.win/lomiri-arch/lomiri

[unityx]
SigLevel = Optional TrustAll
Server = https://st3p40.win/lomiri-arch/unityx
```

Then:

```bash
sudo pacman -Sy
sudo pacman -S --needed $(pacman -Slq lomiri)   # whole Lomiri stack
sudo pacman -S --needed $(pacman -Slq unityx)   # whole UnityX stack
```

Session: pick **Lomiri** in SDDM (Wayland session, `/usr/share/wayland-sessions/lomiri.desktop`).

## Layout

- `lomiri/` — pacman repository database (`lomiri.db`, `lomiri.files`) and packages (`*.pkg.tar.zst`).
- `unityx/` — same for UnityX.
- `pkgbuilds/` — **PKGBUILDs and build instructions** for all 62 Lomiri + 13 UnityX packages
  (sources, checksums, Debian/upstream patches, local `arch-fixes.patch` files, and vendored source
  snapshots where no stable URL exists). See [`pkgbuilds/README.md`](pkgbuilds/README.md).
- `index.html` — GitHub Pages landing page.
- `.nojekyll` — serve files as-is (no Jekyll processing).

## Building from source

Every binary package has a matching PKGBUILD under `pkgbuilds/`. They are provided so the binaries
are reproducible/inspectable; see [`pkgbuilds/README.md`](pkgbuilds/README.md) for source URLs,
patch details, how to run `makepkg`, and how to publish rebuilt packages back into `lomiri/` or
`unityx/`.

## Updating packages

Packages are built on the NUC from the local source trees and packaged with `~/lomiri-arch/package_all.sh`
(`repo-add` writes to `~/lomiri-arch/pkgs/x86_64`, then synced to `/srv/lomiri-repo`).
To publish an update here: copy the rebuilt packages and databases (`lomiri.db`, `lomiri.db.tar.gz`,
`lomiri.files`, `lomiri.files.tar.gz`) into `lomiri/` (same for `unityx/`), commit and push.
GitHub Pages redeploys automatically in ~1 minute.
