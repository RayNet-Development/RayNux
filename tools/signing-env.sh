# shellcheck shell=bash
# Sourced by make-apt-repo.sh / make-pacman-repo.sh.
# Uses the private key in $RAYNUX_SIGNING_KEY (ASCII-armored, e.g. a CI
# secret) in a throwaway GNUPGHOME, or else the caller's keyring with
# $RAYNUX_KEY_ID. Sets KEY_FPR.
if [[ -n "${RAYNUX_SIGNING_KEY:-}" ]]; then
    GNUPGHOME="$(mktemp -d)"
    export GNUPGHOME
    chmod 700 "$GNUPGHOME"
    trap 'rm -rf "$GNUPGHOME"' EXIT
    printf '%s\n' "$RAYNUX_SIGNING_KEY" | gpg --batch --import 2>/dev/null
    KEY_FPR="$(gpg --with-colons --list-secret-keys | awk -F: '/^fpr/ {print $10; exit}')"
elif [[ -n "${RAYNUX_KEY_ID:-}" ]]; then
    KEY_FPR="$RAYNUX_KEY_ID"
else
    echo "Set RAYNUX_SIGNING_KEY (armored private key) or RAYNUX_KEY_ID" >&2
    exit 1
fi
[[ -n "$KEY_FPR" ]] || { echo "no signing key found" >&2; exit 1; }

# Refuse to sign with a key installed systems would not trust.
_pub="$(dirname "${BASH_SOURCE[0]}")/../packages/keys/raynux-archive-key.asc"
if [[ -f "$_pub" ]]; then
    _pub_fpr="$(gpg --with-colons --show-keys "$_pub" | awk -F: '/^fpr/ {print $10; exit}')"
    if [[ "$_pub_fpr" != "$KEY_FPR" ]]; then
        echo "signing key $KEY_FPR does not match packages/keys/raynux-archive-key.asc ($_pub_fpr)" >&2
        exit 1
    fi
else
    echo "warning: packages/keys/raynux-archive-key.asc is missing; installed systems will not trust this repository" >&2
fi
echo "Signing with key $KEY_FPR"
