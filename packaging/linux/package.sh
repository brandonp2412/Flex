#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
bundle=$(realpath "${1:?Flutter release bundle directory required}")
out=$(realpath -m "${2:?Output directory required}")
export PACKAGE_VERSION="${3:?Version required}"
export PACKAGE_ARCH="${4:-amd64}"
case "$PACKAGE_ARCH" in amd64|arm64) ;; *) echo "Unsupported architecture" >&2; exit 1;; esac
[[ "$PACKAGE_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
test -x "$bundle/flex"
test -f "$bundle/lib/libflutter_linux_gtk.so"
test -d "$bundle/data/flutter_assets"
mkdir -p "$out"
export PACKAGE_STAGE=$(mktemp -d)
trap 'rm -rf "$PACKAGE_STAGE"' EXIT
mkdir -p "$PACKAGE_STAGE/opt/flex-gym"
cp -a "$bundle/." "$PACKAGE_STAGE/opt/flex-gym/"
install -Dm755 "$root/packaging/linux/flex-gym" "$PACKAGE_STAGE/usr/bin/flex-gym"
install -Dm644 "$root/packaging/linux/com.presley.flexify.desktop" "$PACKAGE_STAGE/usr/share/applications/com.presley.flexify.desktop"
install -Dm644 "$root/web/icons/Icon-512.png" "$PACKAGE_STAGE/usr/share/icons/hicolor/512x512/apps/com.presley.flexify.png"
install -Dm644 "$root/packaging/linux/com.presley.flexify.metainfo.xml" "$PACKAGE_STAGE/usr/share/metainfo/com.presley.flexify.metainfo.xml"
install -Dm644 "$root/LICENSE.md" "$PACKAGE_STAGE/usr/share/licenses/flex-gym/LICENSE"
sed -e "s|\${PACKAGE_STAGE}|$PACKAGE_STAGE|g" -e "s|\${PACKAGE_ARCH}|$PACKAGE_ARCH|g" -e "s|\${PACKAGE_VERSION}|$PACKAGE_VERSION|g" "$root/packaging/linux/nfpm.yaml" > "$PACKAGE_STAGE/nfpm.yaml"
for format in deb rpm archlinux; do
  nfpm package --config "$PACKAGE_STAGE/nfpm.yaml" --packager "$format" --target "$out/"
done
# Preserve the existing zip asset name for x86-64 consumers.
if [[ "$PACKAGE_ARCH" = amd64 ]]; then zip_name=flex-linux.zip; else zip_name=flex-linux-arm64.zip; fi
(cd "$bundle" && zip -q -r "$out/$zip_name" .)
