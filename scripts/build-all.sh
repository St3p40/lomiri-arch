#!/bin/bash
# Build every package in pkgbuilds/ in dependency order with makepkg.
# Usage: scripts/build-all.sh [OUTPUT_DIR]
# Assumes dependencies/makedepends are already installed (e.g. CI installs the
# current repository packages + base-devel first; local builds need the same).
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/built}"
mkdir -p "$OUT/lomiri" "$OUT/unityx"

ORDER="$(python3 - "$ROOT/pkgbuilds" <<'PY'
import os, sys
base = sys.argv[1]
pkgs = {}
provides = {}
for repo in ("lomiri", "unityx"):
    rdir = os.path.join(base, repo)
    for name in sorted(os.listdir(rdir)):
        sfi = os.path.join(rdir, name, ".SRCINFO")
        if not os.path.isfile(sfi):
            continue
        deps, provs, pname = [], [], None
        for line in open(sfi, errors="replace"):
            line = line.rstrip("\n")
            if line.startswith("\tpkgname = "):
                pname = line.split(" = ", 1)[1].strip()
            elif line.startswith("\tdepends = "):
                deps.append(line.split(" = ", 1)[1].strip())
            elif line.startswith("\tprovides = "):
                provs.append(line.split(" = ", 1)[1].strip())
        pname = pname or name
        pkgs[f"{repo}/{name}"] = deps
        provides.setdefault(pname, f"{repo}/{name}")
        for p in provs:
            provides.setdefault(p, f"{repo}/{name}")

out, state = [], {}
def visit(node, stack):
    if state.get(node) == 2:
        return
    if state.get(node) == 1:
        sys.stderr.write(f"dependency cycle at {node}: {stack}\n")
        return
    state[node] = 1
    for dep in pkgs.get(node, []):
        target = provides.get(dep)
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
for rel in $ORDER; do
  pkg="${rel#*/}"
  repo="${rel%%/*}"
  d="$ROOT/pkgbuilds/$rel"
  echo "=== BUILD $rel $(date +%H:%M:%S) ==="
  if ! ( cd "$d" && LC_ALL=C PKGDEST="$OUT/$repo" makepkg -f --nodeps --noconfirm --nocheck ); then
    echo "=== FAILED $rel ===" >&2
    failed+=("$rel")
  fi
done

if [ "${#failed[@]}" -gt 0 ]; then
  echo "Build failures (${#failed[@]}):" >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "All packages built successfully into $OUT"
