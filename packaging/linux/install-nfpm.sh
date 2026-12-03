#!/usr/bin/env bash
set -euo pipefail
version=2.49.0
case "$(uname -m)" in
  x86_64) arch=x86_64; sha=2afaa5ffb5e3493402e31e7c67a5a1fb42133e3f66fc315ca0051934125561c7;;
  aarch64) arch=arm64; sha=d4eee71839e92c68cbd3b101640bad32d2856fc551acae0635be9118e48c9d9c;;
  *) exit 1;;
esac
dest="${1:?Destination bin directory}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fLsS --retry 3 "https://github.com/goreleaser/nfpm/releases/download/v$version/nfpm_${version}_Linux_${arch}.tar.gz" -o "$tmp/nfpm.tar.gz"
echo "$sha  $tmp/nfpm.tar.gz" | sha256sum -c -
tar -xzf "$tmp/nfpm.tar.gz" -C "$tmp" nfpm
install -Dm755 "$tmp/nfpm" "$dest/nfpm"
