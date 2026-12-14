#!/bin/sh
# Needs Docker. Output: ./out/alpine-lite-*.iso
# WITH_FIREFOX=0 sh build-iso.sh  -> without Firefox (for <=1GB RAM)
set -eu
export ALPINE_VER="${ALPINE_VER:-3.22}" WITH_FIREFOX="${WITH_FIREFOX:-1}"
docker run --rm --privileged -e ALPINE_VER -e WITH_FIREFOX -v "$PWD:/work" "alpine:$ALPINE_VER" sh /work/inner-iso.sh
ls -lh out/*.iso
