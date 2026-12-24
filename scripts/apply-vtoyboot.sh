#!/bin/bash
# Apply the official Ventoy vtoyboot release to a mounted Linux root filesystem.
# Usage: sudo scripts/apply-vtoyboot.sh /mnt/liteos-root /path/to/vtoyboot-release.tar.gz
set -euo pipefail
ROOT=${1:?Usage: apply-vtoyboot.sh ROOTFS VTOYBOOT_ARCHIVE}
ARCHIVE=${2:?Usage: apply-vtoyboot.sh ROOTFS VTOYBOOT_ARCHIVE}
[ "$(id -u)" -eq 0 ] || { echo 'Run as root.' >&2; exit 1; }
[ -d "$ROOT/etc" ] && [ -f "$ROOT/etc/alpine-release" ] || { echo 'ROOTFS does not look like an installed Alpine system.' >&2; exit 1; }
[ -f "$ARCHIVE" ] || { echo 'vtoyboot archive not found.' >&2; exit 1; }
TMP=$(mktemp -d)
cleanup(){ for d in dev proc sys; do mountpoint -q "$ROOT/$d" && umount -R "$ROOT/$d" || true; done; rm -rf "$TMP"; }
trap cleanup EXIT
tar -xf "$ARCHIVE" -C "$TMP"
SCRIPT=$(find "$TMP" -type f -name vtoyboot.sh -print -quit)
[ -n "$SCRIPT" ] || { echo 'The archive does not contain vtoyboot.sh.' >&2; exit 1; }
mkdir -p "$ROOT/tmp/vtoyboot"
cp -a "$(dirname "$SCRIPT")/." "$ROOT/tmp/vtoyboot/"
for d in dev proc sys; do mount --rbind "/$d" "$ROOT/$d"; mount --make-rslave "$ROOT/$d"; done
chroot "$ROOT" /bin/sh -c 'cd /tmp/vtoyboot && sh ./vtoyboot.sh'
echo 'vtoyboot completed. Inspect its output and test the resulting disk on BIOS and UEFI.'
