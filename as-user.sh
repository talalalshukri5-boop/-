#!/bin/sh
set -eu
abuild-keygen -i -a -n
git clone -q --depth=1 -b "${ALPINE_VER}-stable" https://github.com/alpinelinux/aports.git "$HOME/aports"
cp /work/mkimg.lite.sh /work/genapkovl-lite.sh "$HOME/aports/scripts/"
export LITE_OVERLAY=/work/overlay
export LITE_PKGS="$(sh /work/pkglist.sh | grep -v '^#' | tr '\n' ' ')"
cd "$HOME/aports/scripts"
M="https://dl-cdn.alpinelinux.org/alpine/v${ALPINE_VER}"
sh mkimage.sh --tag lite --outdir /work/out --arch x86_64 --profile lite \
    --repository "$M/main" --repository "$M/community"
