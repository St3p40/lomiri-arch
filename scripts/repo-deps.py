#!/usr/bin/env python3
"""Print official-repo dependencies needed to build pkgbuilds/* (depends + makedepends),
normalized and excluding names provided by packages inside this repository."""
import os, re, sys

base = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pkgbuilds")

def norm(dep):
    dep = dep.strip().split(":", 1)[0].strip()
    return re.split(r"[<>=]", dep, maxsplit=1)[0].strip()

ALIASES = {'udev': 'systemd-libs'}
needed, local = set(), set()
for repo in ("lomiri", "unityx"):
    rdir = os.path.join(base, repo)
    if not os.path.isdir(rdir):
        continue
    for name in sorted(os.listdir(rdir)):
        sfi = os.path.join(rdir, name, ".SRCINFO")
        if not os.path.isfile(sfi):
            continue
        for line in open(sfi, errors="replace"):
            line = line.strip()
            if line.startswith("pkgname = "):
                local.add(norm(line.split(" = ", 1)[1]))
            elif line.startswith("provides = "):
                local.add(norm(line.split(" = ", 1)[1]))
            elif line.startswith("depends = ") or line.startswith("makedepends = "):
                d = norm(line.split(" = ", 1)[1])
                if d:
                    needed.add(d)

print("\n".join(sorted(ALIASES.get(x, x) for x in (needed - local))))
