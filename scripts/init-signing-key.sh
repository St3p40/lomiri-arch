#!/bin/bash
# Create a GPG signing key for this repository and export the public key.
# Usage: scripts/init-signing-key.sh "Full Name" "email@example.com"
# The private key stays in ~/.gnupg (never commit it). Supports GPG_PASSPHRASE
# in batch environments; by default gpg prompts interactively for a passphrase.
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 \"Full Name\" \"email@example.com\"" >&2
  exit 1
fi
NAME="$1"; EMAIL="$2"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -n "${GPG_PASSPHRASE:-}" ]; then
  gpg --batch --pinentry-mode loopback --passphrase "$GPG_PASSPHRASE" \
      --quick-generate-key "$NAME <$EMAIL>" ed25519 sign 2y
else
  gpg --quick-generate-key "$NAME <$EMAIL>" ed25519 sign 2y
fi

FPR="$(gpg --list-secret-keys --with-colons "$EMAIL" | awk -F: '/^fpr:/{print $10; exit}')"
if [ -z "$FPR" ]; then
  echo "failed to determine key fingerprint" >&2
  exit 1
fi
gpg --armor --export "$FPR" > "$ROOT/lomiri-arch.gpg"
echo "Created signing key: $FPR"
echo "Public key written to: $ROOT/lomiri-arch.gpg"
echo "Import it on clients with:"
echo "  sudo pacman-key --add lomiri-arch.gpg && sudo pacman-key --lsign-key $FPR"
