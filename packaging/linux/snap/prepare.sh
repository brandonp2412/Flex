#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)
bundle=$(realpath "${1:?Bundle}")
out=$(realpath -m "${2:?Snap project directory}")
version="${3:?Version}"
mkdir -p "$out/snap/gui" "$out/stage/opt/flex-gym"
cp -a "$bundle/." "$out/stage/opt/flex-gym/"
sed "s/^version: .*/version: '$version'/" "$root/packaging/linux/snap/snapcraft.yaml" > "$out/snap/snapcraft.yaml"
install -Dm644 "$root/web/icons/Icon-512.png" "$out/snap/gui/com.presley.flexify.png"
install -Dm644 "$root/web/icons/Icon-512.png" "$out/stage/meta/gui/com.presley.flexify.png"
install -Dm644 "$root/packaging/linux/com.presley.flexify.desktop" "$out/stage/usr/share/applications/com.presley.flexify.desktop"
sed -i 's|^Icon=.*|Icon=\${SNAP}/meta/gui/com.presley.flexify.png|' "$out/stage/usr/share/applications/com.presley.flexify.desktop"
mkdir -p "$out/stage/bin"
cat > "$out/stage/bin/flex-gym" <<'RUN'
#!/bin/sh
export XDG_DATA_HOME="$SNAP_USER_COMMON/data"
export XDG_CONFIG_HOME="$SNAP_USER_COMMON/config"
export XDG_CACHE_HOME="$SNAP_USER_COMMON/cache"
exec "$SNAP/opt/flex-gym/flex" "$@"
RUN
chmod 755 "$out/stage/bin/flex-gym"
install -Dm644 "$root/LICENSE.md" "$out/stage/usr/share/licenses/flex-gym/LICENSE"
