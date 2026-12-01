#!/usr/bin/env bash
# Security hardening: SHA-256 verification for every program setup downloads.
# Expected hashes live in scripts/config/SHA256SUMS ("<sha256>  <file name in the URL>").
# A download that doesn't match, or isn't listed, is deleted and setup stops.
# Set UAIS_ALLOW_UNVERIFIED=1 only to deliberately accept an unlisted file
# (for example after changing a pinned version); a mismatch is never accepted.

CHECKSUM_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../config" && pwd)/SHA256SUMS"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

# verify_download <downloaded file> <url it came from>
verify_download() {
  local file="$1" url="$2"
  local name expected actual
  name="$(basename "${url%%\?*}")"
  expected="$(awk -v n="$name" '$2 == n { print tolower($1); exit }' "$CHECKSUM_FILE" 2>/dev/null)"
  actual="$(sha256_of "$file")"

  if [[ -z "$expected" ]]; then
    if [[ "${UAIS_ALLOW_UNVERIFIED:-}" == "1" ]]; then
      echo "   !!   No pinned checksum for $name; accepted because UAIS_ALLOW_UNVERIFIED=1 (sha256 $actual)" >&2
      return 0
    fi
    echo "   XX   No pinned checksum for $name in scripts/config/SHA256SUMS. Refusing to install it." >&2
    echo "        Add its SHA-256 to that file, or rerun with UAIS_ALLOW_UNVERIFIED=1 if you trust it." >&2
    rm -f "$file"
    return 1
  fi
  if [[ "$actual" != "$expected" ]]; then
    echo "   XX   Checksum mismatch for $name. The download may be corrupted or tampered with." >&2
    echo "        expected $expected" >&2
    echo "        got      $actual" >&2
    rm -f "$file"
    return 1
  fi
  echo "   OK   Verified SHA-256 of $name"
  return 0
}
