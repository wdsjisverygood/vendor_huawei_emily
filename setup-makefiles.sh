#!/usr/bin/env bash
#
# SPDX-License-Identifier: Apache-2.0
#
# The vendor makefiles (Android.bp, emily-vendor.mk, emily-vendor-blobs.mk) in this
# repository are static and checked in, so there is nothing to regenerate here.
# This script just checks that the blobs extracted by extract-files.sh are present.
#
# Usage: ./setup-makefiles.sh
#
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

missing=0
check() {
    if [ -e "$1" ]; then
        echo "  ok      $1"
    else
        echo "  MISSING $1"
        missing=1
    fi
}

echo "[*] checking extracted blobs"
check proprietary/vendor
check proprietary/odm
check vintf/vendor/manifest.xml
check vintf/vendor/compatibility_matrix.xml
check vintf/odm/manifest.xml

echo "[*] checking static makefiles"
check Android.bp
check emily-vendor.mk
check emily-vendor-blobs.mk

if [ "$missing" != "0" ]; then
    echo
    echo "Blobs are not extracted yet. Run:"
    echo "  ./extract-files.sh /path/to/update_full_base.zip"
    exit 1
fi

echo "[*] vendor tree is ready (blobs stay local and are gitignored)"
