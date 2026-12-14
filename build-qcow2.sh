#!/bin/sh
# Needs Debian/Ubuntu host with sudo. Output: ./out/alpine-lite.qcow2
set -eu
ALPINE_VER="${ALPINE_VER:-3.22}"; export WITH_FIREFOX="${WITH_FIREFOX:-1}"
sudo apt-get update
sudo apt-get install -y qemu-utils e2fsprogs dosfstools syslinux extlinux syslinux-common util-linux parted wget git
sudo modprobe nbd || true
sh fetch-themes.sh
[ -f alpine-make-vm-image ] || {
  wget -q https://raw.githubusercontent.com/alpinelinux/alpine-make-vm-image/master/alpine-make-vm-image
  chmod +x alpine-make-vm-image; }
mkdir -p out
PKGS="alpine-base e2fsprogs $(sh pkglist.sh | grep -v '^#' | tr '\n' ' ')"
sudo ./alpine-make-vm-image \
  --image-format qcow2 --image-size 8G \
  --branch "v${ALPINE_VER}" --kernel-flavor lts \
  --packages "$PKGS" \
  --script-chroot out/alpine-lite.qcow2 -- ./setup-in-chroot.sh
sudo chown "$(id -un)" out/alpine-lite.qcow2
ls -lh out/alpine-lite.qcow2
