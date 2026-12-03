#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
bundle=$(realpath "${1:?Bundle}")
out=$(realpath -m "${2:?Output directory}")
version="${3:?Version}"
arch=$(uname -m)
appdir=$(mktemp -d)
trap 'rm -rf "$appdir"' EXIT
mkdir -p "$out" "$appdir/usr/lib/flex" "$appdir/usr/bin"
ln -s ../lib/flex/flex "$appdir/usr/bin/flex-gym"
cp -a "$bundle/." "$appdir/usr/lib/flex/"
install -m644 "$root/packaging/linux/com.presley.flexify.desktop" "$appdir/com.presley.flexify.desktop"
install -m644 "$root/web/icons/Icon-512.png" "$appdir/com.presley.flexify.png"
install -Dm644 "$root/packaging/linux/com.presley.flexify.desktop" "$appdir/usr/share/applications/com.presley.flexify.desktop"
install -Dm644 "$root/web/icons/Icon-512.png" "$appdir/usr/share/icons/hicolor/512x512/apps/com.presley.flexify.png"
install -Dm644 "$root/packaging/linux/com.presley.flexify.metainfo.xml" "$appdir/usr/share/metainfo/com.presley.flexify.appdata.xml"
install -Dm644 "$root/LICENSE.md" "$appdir/usr/share/licenses/flex-gym/LICENSE"
cat > "$appdir/AppRun" <<'RUN'
#!/bin/sh
here=$(dirname "$(readlink -f "$0")")
exec "$here/usr/lib/flex/flex" "$@"
RUN
chmod +x "$appdir/AppRun"
# appimagetool is supplied by the caller and must match the target architecture.
ARCH="$arch" VERSION="$version" APPIMAGE_EXTRACT_AND_RUN=1 appimagetool --runtime-file "${APPIMAGE_RUNTIME:?Pinned runtime required}" "$appdir" "$out/Flex-$version-$arch.AppImage"
