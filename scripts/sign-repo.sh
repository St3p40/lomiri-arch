#!/bin/bash
# Sign all packages (*.pkg.tar.zst) and the repo database in a repo directory.
# Usage: GPGKEY=<fingerprint|key-id> [GPG_PASSPHRASE=...] scripts/sign-repo.sh <dir>
# Works with passphrase-less keys, gpg-agent cached passphrases, or a passphrase
# provided via GPG_PASSPHRASE (batch/CI). Never store the private key in the repo.
set -euo pipefail

DIR="${1:?usage: sign-repo.sh <repo-dir>}"
[ -d "$DIR" ] || { echo "no such dir: $DIR" >&2; exit 1; }
NAME="$(basename "$DIR")"          # lomiri or unityx
GPGKEY="${GPGKEY:-}"
[ -n "$GPGKEY" ] || { echo "GPGKEY is not set" >&2; exit 1; }

GPG=(gpg --batch --yes --local-user "$GPGKEY")
if [ -n "${GPG_PASSPHRASE:-}" ]; then
  GPG+=(--pinentry-mode loopback --passphrase "$GPG_PASSPHRASE")
fi

shopt -s nullglob
pkgs=("$DIR"/*.pkg.tar.zst)
[ "${#pkgs[@]}" -gt 0 ] || { echo "no packages in $DIR" >&2; exit 1; }

# Detached signatures for each package
for p in "${pkgs[@]}"; do
  "${GPG[@]}" --no-armor --detach-sign --output "$p.sig" "$p"
done

# Regenerate database, then sign the .db file actually requested by pacman
repo-add "$DIR/$NAME.db.tar.gz" "${pkgs[@]}" >/dev/null
cp -f "$DIR/$NAME.db.tar.gz" "$DIR/$NAME.db"
cp -f "$DIR/$NAME.files.tar.gz" "$DIR/$NAME.files"
"${GPG[@]}" --no-armor --detach-sign --output "$DIR/$NAME.db.sig" "$DIR/$NAME.db"
cp -f "$DIR/$NAME.db.sig" "$DIR/$NAME.db.tar.gz.sig"
rm -f "$DIR"/*.old
echo "Signed ${#pkgs[@]} packages and database in $DIR"
