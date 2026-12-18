#!/bin/bash
# Sign all packages (*.pkg.tar.zst) and the repo database in a repo directory.
# Usage: GPGKEY=<fingerprint|key-id> [GPG_PASSPHRASE=...] scripts/sign-repo.sh <dir>
# Works with passphrase-less keys, gpg-agent cached passphrases, or a passphrase
# provided via GPG_PASSPHRASE (batch/CI). Never store the private key in the repo.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIR="${1:?usage: sign-repo.sh <repo-dir>}"
[ -d "$DIR" ] || { echo "no such dir: $DIR" >&2; exit 1; }
NAME="$(basename "$DIR")"
GPGKEY="${GPGKEY:-}"
[ -n "$GPGKEY" ] || { echo "GPGKEY is not set" >&2; exit 1; }

GPG=(gpg --batch --yes --local-user "$GPGKEY")
if [ -n "${GPG_PASSPHRASE:-}" ]; then
  GPG+=(--pinentry-mode loopback --passphrase "$GPG_PASSPHRASE")
fi

shopt -s nullglob
pkgs=("$DIR"/*.pkg.tar.zst)
[ "${#pkgs[@]}" -gt 0 ] || { echo "no packages in $DIR" >&2; exit 1; }

for p in "${pkgs[@]}"; do
  "${GPG[@]}" --no-armor --detach-sign --output "$p.sig" "$p"
done

bash "$ROOT/scripts/make-db.sh" "$DIR" >/dev/null
"${GPG[@]}" --no-armor --detach-sign --output "$DIR/$NAME.db.sig" "$DIR/$NAME.db"
cp -f "$DIR/$NAME.db.sig" "$DIR/$NAME.db.tar.gz.sig"
rm -f "$DIR"/*.old
echo "Signed ${#pkgs[@]} packages and database in $DIR"
