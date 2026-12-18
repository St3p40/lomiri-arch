#!/bin/bash
# (Re)generate a clean repo database from all *.pkg.tar.zst in a repo directory.
# Usage: scripts/make-db.sh <lomiri|unityx-repo-dir>
set -euo pipefail
DIR="${1:?usage: make-db.sh <repo-dir>}"
[ -d "$DIR" ] || { echo "no such dir: $DIR" >&2; exit 1; }
NAME="$(basename "$DIR")"
shopt -s nullglob
pkgs=("$DIR"/*.pkg.tar.zst)
[ "${#pkgs[@]}" -gt 0 ] || { echo "no packages in $DIR" >&2; exit 1; }
rm -f "$DIR/$NAME.db.tar.gz" "$DIR/$NAME.files.tar.gz" "$DIR/$NAME.db" "$DIR/$NAME.files" \
      "$DIR/$NAME.db.sig" "$DIR/$NAME.db.tar.gz.sig" "$DIR"/*.old
repo-add "$DIR/$NAME.db.tar.gz" "${pkgs[@]}" >/dev/null
# repo-add creates .db/.files symlinks; replace them with real copies
rm -f "$DIR/$NAME.db" "$DIR/$NAME.files" "$DIR/$NAME.db.sig" "$DIR/$NAME.db.tar.gz.sig"
cp "$DIR/$NAME.db.tar.gz" "$DIR/$NAME.db"
cp "$DIR/$NAME.files.tar.gz" "$DIR/$NAME.files"
echo "Generated $DIR/$NAME.db from ${#pkgs[@]} packages"
