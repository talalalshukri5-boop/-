#!/bin/sh
# Install the exact Bluetooth patch RAM firmware for AzureWave AW-CE123H
# Bluetooth USB ID 13d3:3404 (Broadcom BCM20702A1).
set -eu
FW_DIR="/lib/firmware/brcm"
FW_NAME="BCM20702A1-13d3-3404.hcd"
FW_URL="https://raw.githubusercontent.com/winterheart/broadcom-bt-firmware/master/brcm/${FW_NAME}"
EXPECTED_MD5="1d19be7ef0761c381e687d4deeccb488"

mkdir -p "$FW_DIR"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT HUP INT TERM
if ! wget -q -O "$TMP" "$FW_URL"; then
    echo "LiteOS: ERROR: could not download ${FW_NAME}" >&2
    exit 1
fi
[ -s "$TMP" ] || { echo "LiteOS: ERROR: downloaded Bluetooth firmware is empty" >&2; exit 1; }
ACTUAL_MD5="$(md5sum "$TMP" | awk '{print $1}')"
[ "$ACTUAL_MD5" = "$EXPECTED_MD5" ] || {
    echo "LiteOS: ERROR: Bluetooth firmware checksum mismatch (${ACTUAL_MD5})" >&2
    exit 1
}
install -m 0644 "$TMP" "$FW_DIR/$FW_NAME"
echo "LiteOS: installed verified ${FW_NAME}"
