#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
out=$(realpath -m "${1:?Output directory}")
version="${2:?Version}"
mkdir -p "$out"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
install -Dm755 "$root/packaging/linux/flex-gym" "$tmp/metadata/usr/bin/flex-gym"
install -Dm644 "$root/packaging/linux/com.presley.flexify.desktop" "$tmp/metadata/usr/share/applications/com.presley.flexify.desktop"
install -Dm644 "$root/packaging/linux/com.presley.flexify.metainfo.xml" "$tmp/metadata/usr/share/metainfo/com.presley.flexify.metainfo.xml"
release_date="${PACKAGE_RELEASE_DATE:-$(date -u +%F)}"
sed -i "s|</component>|  <releases><release version=\"$version\" date=\"$release_date\"/></releases>\n</component>|" "$tmp/metadata/usr/share/metainfo/com.presley.flexify.metainfo.xml"
install -Dm644 "$root/web/icons/Icon-512.png" "$tmp/metadata/usr/share/icons/hicolor/512x512/apps/com.presley.flexify.png"
install -Dm644 "$root/LICENSE.md" "$tmp/metadata/usr/share/licenses/flex-gym/LICENSE"
tar -czf "$out/flex-linux-metadata.tar.gz" -C "$tmp" metadata
bundle_sha=$(sha256sum "$out/flex-linux.zip" | cut -d' ' -f1)
metadata_sha=$(sha256sum "$out/flex-linux-metadata.tar.gz" | cut -d' ' -f1)
if [[ -f "$out/flex-linux-arm64.zip" ]]; then
  arm_sha=$(sha256sum "$out/flex-linux-arm64.zip" | cut -d' ' -f1)
else
  arm_sha=UNAVAILABLE
fi
for spec in aur/PKGBUILD.in flatpak/io.github.brandonp2412.Flex.yml.in; do
  name=$(basename "$spec" .in)
  sed -e "s/@VERSION@/$version/g" -e "s/@BUNDLE_SHA@/$bundle_sha/g" -e "s/@METADATA_SHA@/$metadata_sha/g" -e "s/@ARM_SHA@/$arm_sha/g" "$root/packaging/linux/$spec" > "$out/$name"
done
if [[ "$arm_sha" = UNAVAILABLE ]]; then
  sed -i -e "s/'x86_64' 'aarch64'/'x86_64'/" -e '/^source_aarch64=/d' -e '/^sha256sums_aarch64=/d' "$out/PKGBUILD"
  python3 - "$out/io.github.brandonp2412.Flex.yml" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
s = p.read_text()
start = s.rfind('      - type: archive', 0, s.index('flex-linux-arm64.zip'))
end = s.index('      - type: archive', start + 1)
p.write_text(s[:start] + s[end:])
PY
fi
(cd "$out" && find . -maxdepth 1 -type f \( -name '*.zip' -o -name '*.tar.gz' -o -name '*.deb' -o -name '*.rpm' -o -name '*.pkg.tar.zst' -o -name '*.AppImage' -o -name '*.snap' \) -printf '%f\n' | LC_ALL=C sort | xargs sha256sum > SHA256SUMS)
