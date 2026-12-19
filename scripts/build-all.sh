#!/bin/bash
# Build every package in pkgbuilds/ in dependency order with makepkg.
# Usage: scripts/build-all.sh [OUTPUT_DIR]
# By default makepkg verifies that depends/makedepends are installed (no --nodeps).
# Set MAKEPKG_NODEPS=1 to pass --nodeps for quick local rebuilds in a prepared environment.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/built}"
mkdir -p "$OUT/lomiri" "$OUT/unityx" "$OUT/logs"
OUT="$(cd "$OUT" && pwd)"
export PACKAGER="${PACKAGER:-Stepan <sguralmen@gmail.com>}"

MAKEPKG_EXTRA=()
if [ "${MAKEPKG_NODEPS:-0}" = "1" ]; then
  MAKEPKG_EXTRA+=(--nodeps)
fi

# Build only the published packages: disable debug package generation even if
# the host/container /etc/makepkg.conf enables it (debug packages are not part
# of the repositories and would otherwise be copied into built/ and Pages).
MAKEPKG_CONF=""
if [ -r /etc/makepkg.conf ]; then
  MAKEPKG_CONF="$OUT/makepkg.conf"
  sed -E '/^OPTIONS=\(/s/(^|[[:space:]()])debug([[:space:]()])/\1!debug\2/' /etc/makepkg.conf > "$MAKEPKG_CONF"
  if ! grep -qE '^OPTIONS=\(.*!debug' "$MAKEPKG_CONF"; then
    echo "warning: could not disable debug packages in $MAKEPKG_CONF" >&2
  fi
  MAKEPKG_EXTRA+=(--config "$MAKEPKG_CONF")
fi
# Clean package artifacts from an earlier run in the same output directory.
find "$OUT/lomiri" "$OUT/unityx" -maxdepth 1 -name '*.pkg.tar.zst' -delete 2>/dev/null || true

ORDER="$(python3 - "$ROOT/pkgbuilds" <<'PY'
import os, re, sys
base = sys.argv[1]

def norm(dep):
    dep = dep.strip().split(":", 1)[0].strip()  # drop optional description
    dep = re.split(r"[<>=]", dep, maxsplit=1)[0].strip()
    return dep

pkgs = {}
for repo in ("lomiri", "unityx"):
    rdir = os.path.join(base, repo)
    if not os.path.isdir(rdir):
        continue
    for name in sorted(os.listdir(rdir)):
        sfi = os.path.join(rdir, name, ".SRCINFO")
        if not os.path.isfile(sfi):
            continue
        deps, names, provs = [], [], []
        for line in open(sfi, errors="replace"):
            line = line.strip()
            if line.startswith("pkgname = "):
                names.append(norm(line.split(" = ", 1)[1]))
            elif line.startswith("depends = ") or line.startswith("makedepends = "):
                d = norm(line.split(" = ", 1)[1])
                if d:
                    deps.append(d)
            elif line.startswith("provides = "):
                provs.append(norm(line.split(" = ", 1)[1]))
        node = f"{repo}/{name}"
        pkgs[node] = {"deps": deps, "names": names or [name], "provs": provs}

providers = {}
for node, info in pkgs.items():
    for n in info["names"] + info["provs"]:
        providers.setdefault(n, node)

out, state = [], {}
def visit(node, stack):
    if state.get(node) == 2:
        return
    if state.get(node) == 1:
        sys.stderr.write(f"dependency cycle: {' -> '.join(stack + [node])}\n")
        return
    state[node] = 1
    for dep in pkgs.get(node, {}).get("deps", []):
        target = providers.get(dep)
        if target and target != node:
            visit(target, stack + [node])
    state[node] = 2
    out.append(node)

for node in sorted(pkgs):
    visit(node, [])
print("\n".join(out))
PY
)" || { echo "failed to compute build order" >&2; exit 1; }

failed=()
total=0
while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  total=$((total + 1))
  pkg="${rel#*/}"
  repo="${rel%%/*}"
  d="$ROOT/pkgbuilds/$rel"
  log="$OUT/logs/${repo}-${pkg}.log"
  echo "=== [$total] BUILD $rel $(date +%H:%M:%S) ==="
  ( cd "$d" && LC_ALL=C PKGDEST="$OUT/$repo" makepkg -f --noconfirm --nocheck "${MAKEPKG_EXTRA[@]}" ) >"$log" 2>&1
  rc=$?
  # Defensive: never leave *-debug-* packages in the output tree.
  find "$OUT/$repo" -maxdepth 1 -name '*-debug-*.pkg.tar.zst' -delete 2>/dev/null || true
  if [ "$rc" -ne 0 ]; then
    echo "=== FAILED $rel rc=$rc ($log) ===" >&2
    tail -n 25 "$log" >&2
    failed+=("$rel")
  else
    echo "=== OK $rel $(date +%H:%M:%S) ==="
  fi
done <<< "$ORDER"

if [ "${#failed[@]}" -gt 0 ]; then
  echo "Build failures (${#failed[@]}):" >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "All $total packages built successfully into $OUT"
