#!/bin/bash
set -euo pipefail
ROOTFS=${1:?usage: build-initramfs.sh ROOTFS OUTPUT}
OUT=${2:?usage: build-initramfs.sh ROOTFS OUTPUT}
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE"/{bin,sbin,etc,dev,proc,sys,run,newroot,cdrom,lower,upper,work,lib/modules,lib/firmware}
cp "$ROOTFS/bin/busybox" "$STAGE/bin/busybox"
# Alpine's BusyBox is dynamically linked against musl; bring its loader and libraries.
cp -a "$ROOTFS"/lib/*.so* "$STAGE/lib/" 2>/dev/null || true
if [ -d "$ROOTFS/usr/lib" ]; then cp -a "$ROOTFS"/usr/lib/*.so* "$STAGE/lib/" 2>/dev/null || true; fi
[ ! -x "$ROOTFS/sbin/modprobe" ] || cp "$ROOTFS/sbin/modprobe" "$STAGE/sbin/modprobe"
# Kernel modules must match the exact kernel shipped in this image.
KVER="$(basename "$(find "$ROOTFS/lib/modules" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1)")"
[ -n "$KVER" ] || { echo "LiteOS: initramfs kernel modules missing" >&2; exit 1; }
cp -a "$ROOTFS/lib/modules/$KVER" "$STAGE/lib/modules/"
# Copy only firmware areas needed for the documented live hardware paths.
for fwdir in brcm amd radeon rtl ath9k ath10k iwlwifi realtek rtsx; do
    [ ! -d "$ROOTFS/lib/firmware/$fwdir" ] || cp -a "$ROOTFS/lib/firmware/$fwdir" "$STAGE/lib/firmware/"
done
# BusyBox provides mount, modprobe, switch_root, sleep, sh, mountpoint, etc.
# Create applet links inside initramfs without relying on host BusyBox.
for app in sh mount umount mkdir mknod sleep cat grep switch_root mountpoint modprobe; do
  ln -sf busybox "$STAGE/bin/$app"
done
ln -sf ../bin/busybox "$STAGE/sbin/init"
cp "$(dirname "$0")/live-init" "$STAGE/init"
cp "$(dirname "$0")/liteos-broadcom" "$STAGE/sbin/liteos-broadcom"
chmod 0755 "$STAGE/init" "$STAGE/sbin/liteos-broadcom"
# Build a deterministic gzip-compressed newc archive.
(cd "$STAGE" && find . -print0 | sort -z | cpio --null -o --format=newc 2>/dev/null | gzip -9) > "$OUT"
