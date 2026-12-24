#!/bin/bash
# Creates bootable raw disk image and fixed-size VHD. Run as root on Ubuntu CI.
set -euo pipefail
ROOTFS=${1:?usage: build-disk-images.sh ROOTFS INITRAMFS OUTDIR}
INITRD=${2:?usage: build-disk-images.sh ROOTFS INITRAMFS OUTDIR}
OUT=${3:?usage: build-disk-images.sh ROOTFS INITRAMFS OUTDIR}
SIZE_MB=${LITEOS_DISK_SIZE_MB:-4096}
mkdir -p "$OUT"
RAW="$OUT/LiteOS.img"
MNT=$(mktemp -d)
LOOP=""
cleanup(){ [ -n "$LOOP" ] && losetup -d "$LOOP" || true; mountpoint -q "$MNT" && umount -R "$MNT" || true; rmdir "$MNT" 2>/dev/null || true; }
trap cleanup EXIT
rm -f "$RAW" "$OUT/LiteOS.vhd"
truncate -s "${SIZE_MB}M" "$RAW"
parted -s "$RAW" mklabel gpt
parted -s "$RAW" mkpart BIOS 1MiB 3MiB
parted -s "$RAW" set 1 bios_grub on
parted -s "$RAW" mkpart ESP fat32 3MiB 515MiB
parted -s "$RAW" set 2 esp on
parted -s "$RAW" mkpart primary ext4 515MiB 100%
LOOP=$(losetup --find --show --partscan "$RAW")
udevadm settle || true
ESP="${LOOP}p2"
PART="${LOOP}p3"
for _ in $(seq 1 20); do [ -b "$PART" ] && [ -b "$ESP" ] && break; sleep 1; done
[ -b "$PART" ] && [ -b "$ESP" ] || { echo "Disk partitions were not created" >&2; exit 1; }
mkfs.vfat -F32 -n LITEOS_EFI "$ESP"
mkfs.ext4 -F -L LITEOS "$PART"
mount "$PART" "$MNT"
mkdir -p "$MNT/boot/efi"
mount "$ESP" "$MNT/boot/efi"
cp -a "$ROOTFS"/. "$MNT"/
mkdir -p "$MNT/boot/grub"
cp "$ROOTFS/boot/vmlinuz-lts" "$MNT/boot/vmlinuz"
cp "$INITRD" "$MNT/boot/initramfs-liteos"
cat > "$MNT/boot/grub/grub.cfg" <<'GRUB'
set timeout=5
set default=0
menuentry "LiteOS (Ventoy Linux vDisk)" {
    search --no-floppy --label LITEOS --set=root
    linux /boot/vmlinuz root=LABEL=LITEOS rw rootfstype=ext4 quiet
    initrd /boot/initramfs-liteos
}
GRUB
# GRUB needs access to device nodes and kernel interfaces while installing both firmware targets.
for d in dev proc sys; do mount --rbind "/$d" "$MNT/$d"; mount --make-rslave "$MNT/$d"; done
chroot "$MNT" grub-install --target=i386-pc --boot-directory=/boot "$LOOP"
chroot "$MNT" grub-install --target=x86_64-efi --efi-directory=/boot/efi --boot-directory=/boot --bootloader-id=LiteOS --removable --no-nvram
sync
umount -R "$MNT"
losetup -d "$LOOP"; LOOP=""
# Convert raw image into fixed-size VHD (not dynamic, not VHDX).
qemu-img convert -f raw -O vpc -o subformat=fixed "$RAW" "$OUT/LiteOS.vhd"
# vtoyboot must be applied inside the installed Linux system before using the .vtoy suffix.
