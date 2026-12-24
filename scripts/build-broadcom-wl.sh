#!/bin/sh
# Build Broadcom's proprietary STA (wl) module for the exact Alpine linux-lts kernel.
# The archived source is third-party and its license must be reviewed by the user.
set -eu

ARCH="$(apk --print-arch)"
if [ "$ARCH" != "x86_64" ]; then
    echo "LiteOS: wl driver build skipped on $ARCH (this source tree is 64-bit only)."
    exit 0
fi

apk add --no-cache git alpine-sdk linux-headers linux-lts-dev
KVER="$(basename "$(find /lib/modules -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1)")"
[ -n "$KVER" ] || { echo "LiteOS: no installed kernel module directory" >&2; exit 0; }
KDIR="/lib/modules/$KVER/build"
[ -e "$KDIR/Makefile" ] || { echo "LiteOS: kernel headers missing for $KVER; skipping wl" >&2; apk del git alpine-sdk linux-headers linux-lts-dev >/dev/null 2>&1 || true; exit 0; }
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# Archived Alpine community build source; do not silently substitute another driver.
if ! git clone --depth 1 --branch patch-linux4.7 https://github.com/antoineco/broadcom-wl.git "$TMP/broadcom-wl"; then
    echo "LiteOS: could not fetch wl source; open Broadcom drivers remain enabled." >&2
    apk del git alpine-sdk linux-headers linux-lts-dev >/dev/null 2>&1 || true
    exit 0
fi
if make -C "$TMP/broadcom-wl" KBUILD_DIR="$KDIR" && [ -s "$TMP/broadcom-wl/wl.ko" ]; then
    install -D -m 0644 "$TMP/broadcom-wl/wl.ko" "/lib/modules/$KVER/extra/wl.ko"
    depmod -a "$KVER"
    echo "LiteOS: built wl.ko for $KVER"
else
    echo "LiteOS: Broadcom wl did not compile against $KVER; open drivers remain enabled." >&2
fi
apk del git alpine-sdk linux-headers linux-lts-dev >/dev/null 2>&1 || true
