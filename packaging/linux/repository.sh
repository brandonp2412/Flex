#!/usr/bin/env bash
set -euo pipefail
dist=$(realpath "${1:?Package directory}")
out=$(realpath -m "${2:?Repository output directory}")
fingerprint="${3:?Signing key fingerprint}"
[[ "$fingerprint" =~ ^[A-F0-9]{40}$ ]]
mkdir -p "$out"/{apt,rpm,arch}
gpg --batch --armor --export "$fingerprint" > "$out/flex-gym.asc"
gpg --batch --export "$fingerprint" > "$out/flex-gym.gpg"
test -s "$out/flex-gym.gpg"
mkdir -p "$out/apt/pool/main/f/flex-gym"
cp "$dist"/*.deb "$out/apt/pool/main/f/flex-gym/"
(
  cd "$out/apt"
  for arch in amd64 arm64; do
    if ! compgen -G "pool/main/f/flex-gym/*_${arch}.deb" >/dev/null; then continue; fi
    mkdir -p "dists/stable/main/binary-$arch"
    apt-ftparchive -a "$arch" packages pool > "dists/stable/main/binary-$arch/Packages"
    gzip -n -c "dists/stable/main/binary-$arch/Packages" > "dists/stable/main/binary-$arch/Packages.gz"
  done
  apt-ftparchive -o APT::FTPArchive::Release::Origin=Flex \
    -o APT::FTPArchive::Release::Label=Flex \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Architectures="amd64 arm64" \
    -o APT::FTPArchive::Release::Components=main release dists/stable > dists/stable/Release
  gpg --batch --yes --local-user "$fingerprint" --clearsign --output dists/stable/InRelease dists/stable/Release
  gpg --batch --yes --local-user "$fingerprint" --armor --detach-sign --output dists/stable/Release.gpg dists/stable/Release
)
for arch in x86_64 aarch64; do
  shopt -s nullglob
  rpms=("$dist"/*."$arch".rpm)
  pkgs=("$dist"/*-"$arch".pkg.tar.zst)
  if (("${#rpms[@]}")); then
    mkdir -p "$out/rpm/$arch"
    cp "${rpms[@]}" "$out/rpm/$arch/"
    for rpm in "$out/rpm/$arch/"*.rpm; do
      rpmsign --define "_gpg_name $fingerprint" --define "_gpg_path $GNUPGHOME" --define "__gpg $(command -v gpg)" --addsign "$rpm"
    done
    createrepo_c "$out/rpm/$arch"
    gpg --batch --yes --local-user "$fingerprint" --armor --detach-sign "$out/rpm/$arch/repodata/repomd.xml"
  fi
  if (("${#pkgs[@]}")); then
    mkdir -p "$out/arch/$arch"
    cp "${pkgs[@]}" "$out/arch/$arch/"
    (
      cd "$out/arch/$arch"
      for pkg in *.pkg.tar.zst; do
        gpg --batch --yes --local-user "$fingerprint" --detach-sign "$pkg"
      done
      # repo-add is available on Arch or Ubuntu's pacman-package-manager.
      repo-add flex-gym.db.tar.gz *.pkg.tar.zst
      # GitHub Pages cannot serve symlinks: replace the aliases with regular files.
      rm -f flex-gym.db flex-gym.files
      cp flex-gym.db.tar.gz flex-gym.db
      cp flex-gym.files.tar.gz flex-gym.files
      gpg --batch --yes --local-user "$fingerprint" --detach-sign flex-gym.db
      gpg --batch --yes --local-user "$fingerprint" --detach-sign flex-gym.files
    )
  fi
done
