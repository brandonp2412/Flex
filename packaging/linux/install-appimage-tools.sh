#!/usr/bin/env bash
set -euo pipefail
dest="${1:?Destination bin directory}"
mkdir -p "$dest"
case "$(uname -m)" in
  x86_64) arch=x86_64; tool_sha=ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0; runtime_sha=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d;;
  aarch64) arch=aarch64; tool_sha=f0837e7448a0c1e4e650a93bb3e85802546e60654ef287576f46c71c126a9158; runtime_sha=00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444;;
  *) exit 1;;
esac
curl -fLsS --retry 3 "https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-$arch.AppImage" -o "$dest/appimagetool"
curl -fLsS --retry 3 "https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-$arch" -o "$dest/appimage-runtime"
echo "$tool_sha  $dest/appimagetool" | sha256sum -c -
echo "$runtime_sha  $dest/appimage-runtime" | sha256sum -c -
chmod 755 "$dest/appimagetool"
