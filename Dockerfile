# LiteOS minimal Alpine rootfs. Docker selects x86 or x86_64 via --platform.
FROM alpine:3.25
LABEL org.opencontainers.image.title="LiteOS" \
      org.opencontainers.image.description="Minimal Alpine-based live Linux with laptop hardware support"

RUN printf '%s\n' \
  'https://dl-cdn.alpinelinux.org/alpine/v3.25/main' \
  'https://dl-cdn.alpinelinux.org/alpine/v3.25/community' > /etc/apk/repositories && \
  apk add --no-cache \
    alpine-base bash busybox busybox-extras \
    linux-lts linux-firmware \
    e2fsprogs dosfstools util-linux squashfs-tools kmod \
    dhcpcd iproute2 iputils iw wireless-tools wpa_supplicant bluez \
    ca-certificates nano less file pciutils usbutils \
    ethtool \
    mesa-dri-gallium mesa-gl openbox tint2 rofi \
    alsa-utils \
    && apk add --no-cache --no-scripts grub grub-bios grub-efi mtools \
    && rm -rf /var/cache/apk/*

# Firmware is split into optional packages in Alpine.
RUN for p in linux-firmware-brcm linux-firmware-amdgpu linux-firmware-radeon linux-firmware-realtek linux-firmware-ath9k; do \
      apk add --no-cache "$p" || echo "LiteOS: optional firmware package unavailable: $p"; \
    done

COPY scripts/ /usr/local/bin/
COPY config/ /etc/liteos/
RUN chmod 0755 /usr/local/bin/* && \
    /usr/local/bin/install-broadcom-bt-firmware.sh && \
    /usr/local/bin/build-broadcom-wl.sh && \
    test -s /lib/firmware/brcm/BCM20702A1-13d3-3404.hcd && \
    mkdir -p /run/openrc /etc/modules-load.d && \
    printf '%s\n' \
      'radeon' 'amdgpu' 'drm' 'r8169' 'r8168' \
      'ath9k' 'iwlwifi' 'btusb' 'bluetooth' \
      'xhci_pci' 'ehci_pci' 'usb_storage' 'uas' 'sd_mod' 'ahci' \
      'snd_hda_intel' 'snd_hda_codec_realtek' > /etc/modules-load.d/liteos.conf && \
    rc-update add devfs sysinit && \
    rc-update add procfs sysinit && \
    rc-update add sysfs sysinit && \
    rc-update add networking boot || true
RUN printf '%s\n' 'LiteOS minimal Alpine Linux' > /etc/issue && \
    printf '%s\n' 'root:root' > /root/.liteos-default-account
CMD ["/sbin/init"]
