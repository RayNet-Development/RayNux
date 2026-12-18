#!/bin/bash
# Create the Raynux archive signing key (run once, on a trusted machine).
#
#   tools/make-signing-key.sh
#
# Writes:
#   packages/keys/raynux-archive-key.asc   public key  -> commit this
#   raynux-archive-key.private.asc         private key -> add as the GitHub
#                                          secret RAYNUX_SIGNING_KEY, keep an
#                                          offline backup, then delete it
# The key has no passphrase so CI can sign unattended; protect the secret.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PUB="$ROOT/packages/keys/raynux-archive-key.asc"
PRIV="$ROOT/raynux-archive-key.private.asc"
UID_STR="${RAYNUX_KEY_UID:-Raynux Archive Signing Key}"

[[ -e "$PUB" ]] && { echo "$PUB already exists; not overwriting" >&2; exit 1; }

GNUPGHOME="$(mktemp -d)"
export GNUPGHOME
trap 'rm -rf "$GNUPGHOME"' EXIT

gpg --batch --passphrase '' --quick-generate-key "$UID_STR" ed25519 sign 5y
fpr="$(gpg --with-colons --list-keys | awk -F: '/^fpr/ {print $10; exit}')"
gpg --armor --export "$fpr" > "$PUB"
(umask 077 && gpg --armor --export-secret-keys "$fpr" > "$PRIV")

echo "Fingerprint: $fpr"
echo "Public key:  $PUB (commit it)"
echo "Private key: $PRIV (store as secret RAYNUX_SIGNING_KEY, then delete)"
