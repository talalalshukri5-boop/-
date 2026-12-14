#!/bin/sh
# Runs inside the new system (chroot) while building the qcow2. Project dir is at /mnt
set -eu
echo "alpine-lite" > /etc/hostname
cp -a /mnt/overlay/. /
chmod 755 /usr/local/bin/* /etc/local.d/* 2>/dev/null || true
rm -f /etc/network/interfaces
for s in devfs dmesg udev udev-trigger; do rc-update add $s sysinit 2>/dev/null || true; done
rc-update del mdev sysinit 2>/dev/null || true
rc-update del networking boot 2>/dev/null || true
for s in modules cgroups; do rc-update add $s boot 2>/dev/null || true; done
for s in udev-postmount dbus elogind alsa acpid tlp bluetooth networkmanager lightdm local; do rc-update add $s default 2>/dev/null || true; done
adduser -D -s /bin/sh user
echo "user:alpine" | chpasswd
echo "root:alpine" | chpasswd
for g in wheel video audio input plugdev netdev; do addgroup user $g 2>/dev/null || true; done
chown -R user:user /home/user
# nomodeset by default (switch later with: lite-gpu-mode accel)
if [ -f /etc/update-extlinux.conf ]; then
  grep -q nomodeset /etc/update-extlinux.conf || sed -i 's/^default_kernel_opts="/&nomodeset /' /etc/update-extlinux.conf
  update-extlinux 2>/dev/null || true
fi
[ -f /boot/extlinux.conf ] && sed -i '/APPEND/{/nomodeset/!s/$/ nomodeset/}' /boot/extlinux.conf || true
rc-update add waydroid-container default 2>/dev/null || true
