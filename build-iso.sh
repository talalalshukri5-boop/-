#!/bin/bash
# Reproducible builder. Requires Docker, squashfs-tools, xorriso, grub-pc-bin, grub-efi-amd64-bin, cpio.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
IMAGE_NAME=liteos-rootfs:build
DOCKER_PLATFORM="${DOCKER_PLATFORM:-linux/amd64}"
MAX_ISO_SIZE_BYTES="${MAX_ISO_SIZE_BYTES:-2000000000}"
WORK="$ROOT/output"
ROOTFS="$WORK/rootfs"
ISO_TREE="$WORK/iso"
mkdir -p "$WORK"
rm -rf "$ROOTFS" "$ISO_TREE"
mkdir -p "$ROOTFS" "$ISO_TREE/boot/grub" "$ISO_TREE/live"

echo '[1/6] Building minimal Alpine root filesystem...'
docker build --pull --platform "$DOCKER_PLATFORM" -t "$IMAGE_NAME" .
CID=$(docker create "$IMAGE_NAME")
trap 'docker rm -f "$CID" >/dev/null 2>&1 || true' EXIT
docker export "$CID" | tar -x -C "$ROOTFS"
docker rm "$CID" >/dev/null
trap - EXIT

KERNEL="$ROOTFS/boot/vmlinuz-lts"
[ -s "$KERNEL" ] || { echo 'Alpine linux-lts kernel missing: /boot/vmlinuz-lts' >&2; exit 1; }
cp "$KERNEL" "$ISO_TREE/boot/vmlinuz"

echo '[2/6] Building live initramfs...'
chmod +x scripts/build-initramfs.sh
scripts/build-initramfs.sh "$ROOTFS" "$WORK/initramfs-liteos.gz"
cp "$WORK/initramfs-liteos.gz" "$ISO_TREE/boot/initramfs-liteos"

echo '[3/6] Compressing minimal root filesystem...'
find "$ROOTFS/var/cache" "$ROOTFS/var/log" "$ROOTFS/tmp" "$ROOTFS/root/.cache" \
  -mindepth 1 -delete 2>/dev/null || true
rm -rf \
  "$ROOTFS/usr/share/doc" \
  "$ROOTFS/usr/share/man" \
  "$ROOTFS/usr/share/info" \
  "$ROOTFS/var/cache/apk" \
  "$ROOTFS/root/.cache" \
  "$ROOTFS/tmp"/*
mkdir -p "$ROOTFS/tmp"

# Keep locale data only for C and the US-en locale so the base system stays small.
if [ -d "$ROOTFS/usr/share/locale" ]; then
  find "$ROOTFS/usr/share/locale" -mindepth 1 -maxdepth 1 \
    ! -name C ! -name C.UTF-8 ! -name en ! -name en_US -exec rm -rf {} +
fi

mksquashfs "$ROOTFS" "$ISO_TREE/live/filesystem.squashfs" \
  -comp xz -Xbcj x86 -b 1M -Xdict-size 1M -noappend -no-exports -no-recovery

cat > "$ISO_TREE/boot/grub/grub.cfg" <<'GRUB'
set timeout=5
set default=0
menuentry "LiteOS Live (normal graphics)" {
    linux /boot/vmlinuz quiet root=live
    initrd /boot/initramfs-liteos
}
menuentry "LiteOS Live (safe graphics - nomodeset)" {
    linux /boot/vmlinuz nomodeset modprobe.blacklist=amdgpu,radeon quiet root=live
    initrd /boot/initramfs-liteos
}
menuentry "LiteOS Live (force legacy Radeon driver)" {
    linux /boot/vmlinuz radeon.modeset=1 amdgpu.modeset=0 quiet root=live
    initrd /boot/initramfs-liteos
}
GRUB

echo '[4/6] Creating hybrid BIOS/UEFI ISO...'
grub-mkrescue -o "$WORK/LiteOS.iso" "$ISO_TREE"
ISO_SIZE=$(stat -c%s "$WORK/LiteOS.iso")
printf 'LiteOS.iso size: %s bytes (%.2f GB)\n' \
  "$ISO_SIZE" "$(awk -v s="$ISO_SIZE" 'BEGIN { print s/1000000000 }')"
if [ "$ISO_SIZE" -gt "$MAX_ISO_SIZE_BYTES" ]; then
  echo "LiteOS.iso exceeds the ${MAX_ISO_SIZE_BYTES}-byte size limit" >&2
  exit 1
fi

if [ "${BUILD_VDISK:-1}" = "1" ]; then
  echo '[5/6] Creating raw IMG and fixed VHD...'
  scripts/build-disk-images.sh "$ROOTFS" "$WORK/initramfs-liteos.gz" "$WORK"
else
  echo '[5/6] VDisk creation disabled.'
fi

echo '[6/6] Validating output files...'
test -s "$WORK/LiteOS.iso"
file "$WORK/LiteOS.iso"
if [ -f "$WORK/LiteOS.img" ]; then test -s "$WORK/LiteOS.img"; test -s "$WORK/LiteOS.vhd"; fi
printf '
Build outputs are in %s
' "$WORK"
