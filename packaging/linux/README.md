# Linux distribution

The existing release workflow builds the pinned Flutter SDK and wraps its complete Linux bundle using nFPM. It preserves the historical Linux application ID and native database location. Packages use `flex-gym` to avoid the lexical analyser package `flex`.

## Install from GitHub Releases

Download the matching architecture from [Releases](https://github.com/brandonp2412/Flex/releases/latest).

| Distribution | Command |
| --- | --- |
| Debian/Ubuntu | `sudo apt install ./flex-gym_*_amd64.deb` |
| Fedora | `sudo dnf install ./flex-gym-*.x86_64.rpm` |
| openSUSE | `sudo zypper install ./flex-gym-*.x86_64.rpm` (dependency compatibility must be verified) |
| Arch | `sudo pacman -U ./flex-gym-*-x86_64.pkg.tar.zst` |
| AppImage | `chmod +x Flex-*.AppImage && ./Flex-*.AppImage` |

AppImage currently uses host GTK 3, GStreamer and other system libraries; it is not a fully self-contained build. ARM64 artifacts are published only if the native CI job succeeds. Do not install both the AUR and native Arch package simultaneously.

## Signed package repositories

The release workflow builds APT, RPM and Pacman indexes and signs them using the dedicated signing key provided through the protected `FLEX_PACKAGE_SIGNING_KEY` repository secret. The Pages workflow includes the signed repository archive at `https://brandonp2412.github.io/Flex/packages/` when available. These endpoints are not active until a successful signed release. Verify the signing key fingerprint through a trusted upstream channel before enrolling it. The expected fingerprint is `87CD3DC47D965D2129CC3C5A3D4E7A5140734624`.

- APT: `deb [signed-by=/usr/share/keyrings/flex-gym.gpg] https://brandonp2412.github.io/Flex/packages/apt stable main`.
- DNF: baseurl `https://brandonp2412.github.io/Flex/packages/rpm/$basearch/`, `gpgcheck=1`, `repo_gpgcheck=1`, gpgkey URL `https://brandonp2412.github.io/Flex/packages/flex-gym.asc`.
- Pacman: `[flex-gym]`, `SigLevel = Required DatabaseRequired`, `Server = https://brandonp2412.github.io/Flex/packages/arch/$arch`. Import and locally trust the verified public key.

## Store enrollment

The generated `PKGBUILD` and Flatpak manifest are attached to each release. The Flatpak ID is `io.github.brandonp2412.Flex` to support Flathub's GitHub ownership verification; the historical GTK ID is retained inside the sandbox. The store build workflow produces a standalone Snap and Flatpak bundle, independently from mobile and Windows releases. Snap Store publishing requires registration of `flex-gym` and a scoped `SNAPCRAFT_STORE_CREDENTIALS` export-login secret.

For AUR, register `flex-gym-bin`, add the release's PKGBUILD, run `makepkg --printsrcinfo > .SRCINFO`, test with makepkg, and push to AUR. For Flathub, test the manifest on both supported architectures, submit it through Flathub's new app process, and enable the external data checker. These store listings are not yet published. Native and sandboxed installations use different storage roots; export an in-app backup before switching distribution formats, then restore it into the new installation. Snap stores data under `SNAP_USER_COMMON` to retain it across revisions. Do not delete the original data before verifying restore.

## Build locally

```sh
packaging/linux/install-nfpm.sh /tmp/flex-bin
packaging/linux/install-appimage-tools.sh /tmp/flex-bin
export PATH="/tmp/flex-bin:$PATH"
export APPIMAGE_RUNTIME=/tmp/flex-bin/appimage-runtime
flutter build linux --release
packaging/linux/package.sh build/linux/x64/release/bundle /tmp/flex-dist 2.2.49 amd64
packaging/linux/appimage.sh build/linux/x64/release/bundle /tmp/flex-dist 2.2.49
packaging/linux/metadata.sh /tmp/flex-dist 2.2.49
```

Use an Ubuntu 24.04 build environment for distribution, not a newer rolling-release host. CI uses pinned nFPM and AppImage tools and verifies their SHA-256 digests.
