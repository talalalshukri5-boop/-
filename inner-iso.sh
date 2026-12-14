#!/bin/sh
# Runs INSIDE the alpine container (root)
set -eu
apk add --no-cache alpine-sdk alpine-conf xorriso squashfs-tools syslinux \
    grub grub-efi grub-bios mtools dosfstools sudo git bash wget
adduser -D build; addgroup build abuild
echo "build ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/build
mkdir -p /work/out; chmod 777 /work/out
sh /work/fetch-themes.sh
chmod -R a+rX /work/overlay
su build -c "ALPINE_VER=$ALPINE_VER WITH_FIREFOX=${WITH_FIREFOX:-1} sh /work/as-user.sh"
