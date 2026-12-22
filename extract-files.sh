#!/usr/bin/env bash
#
# SPDX-License-Identifier: Apache-2.0
#
# Extract EVERYTHING this device needs from your own EMUI 9.1.0.312 (EML-AL00)
# firmware, including the camera blobs and the stock camera app, into this
# vendor tree on your machine:
#
#   proprietary/vendor, proprietary/odm   vendor / odm blobs (incl. camera)
#   vintf/                                VINTF manifests
#   system/app/HwCamera2/                 stock camera app (from PRODUCT)
#   system/lib, system/lib64              EMUI camera / filter native libs
#   system/framework/hwpostcamera.jar     camera framework jar
#
# The public repository ships no blobs at all. Everything extracted here stays
# local (proprietary/, vintf/, system/ are gitignored).
#
# The script only reads the firmware path you pass in. It never downloads
# anything and contains no Huawei code or blob data.
#
# Usage:
#   ./extract-files.sh /path/to/update_full_base.zip
#   ./extract-files.sh /path/to/update_full_base_dir   # directory with UPDATE.APP
#   ./extract-files.sh /path/to/UPDATE.APP
#
# Requires: python3, unzip (optional), debugfs (e2fsprogs), patch
# Disk: ~6 GB free in .extract_work while running (raw images are removed after use)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE"
WORK="${WORK:-$ROOT/.extract_work}"

# EMUI camera / filter libs used by HwCamera2 (32 + 64 bit)
CAMERA_LIBS=(
    libCameraHwExtend.so libFaceRecognizeSendImage.so libFaceSDK.so libHwAlgo.so
    libHwPostCamera_jni.so libHwTmr.so libhwaa.so libhwaa_jni.so
    libhwfilter_hisi.so libhwomnidirec_algo_kirin970.so libiawarecamera.so
    libimedia_filters.so libmorpho_effect_library5.so
    libomni_directional_algoclient_jni.so libsecapi_interface.so libvislib_jni.so
)

SRC="${1:-}"
if [ -z "$SRC" ]; then
    echo "usage: $0 <update_full_base.zip | dir with UPDATE.APP | UPDATE.APP>" >&2
    exit 1
fi

mkdir -p "$WORK"

if [ -d "$SRC" ]; then
    APP="$SRC/UPDATE.APP"
elif [[ "$SRC" == *.zip ]]; then
    echo "[*] unzipping UPDATE.APP from $SRC"
    unzip -o -q "$SRC" UPDATE.APP -d "$WORK" || unzip -o -q "$SRC" -d "$WORK"
    APP="$(find "$WORK" -maxdepth 2 -name UPDATE.APP | head -n 1)"
else
    APP="$SRC"
fi

if [ ! -f "$APP" ]; then
    echo "UPDATE.APP not found: $APP" >&2
    exit 1
fi

echo "[*] extracting VENDOR / ODM / PRODUCT / SYSTEM from UPDATE.APP"
python3 "$HERE/extract_update_app.py" "$APP" "$WORK" VENDOR ODM PRODUCT SYSTEM

raw() {  # raw <name> -> prints raw image path, removes sparse img
    python3 "$HERE/sparse2raw.py" "$WORK/$1.img" "$WORK/$1_raw.img" >/dev/null
    echo "$WORK/$1_raw.img"
}

# --- vendor / odm blobs (includes camera) ---
VENDOR_RAW="$(raw VENDOR)"
ODM_RAW="$(raw ODM)"

VENDOR_OUT="$ROOT/proprietary/vendor"
ODM_OUT="$ROOT/proprietary/odm"
echo "[*] dumping vendor -> $VENDOR_OUT"
rm -rf "$VENDOR_OUT" "$ODM_OUT"
mkdir -p "$VENDOR_OUT" "$ODM_OUT"
debugfs -R "rdump / $VENDOR_OUT" "$VENDOR_RAW" >/dev/null 2>&1 || true
echo "[*] dumping odm -> $ODM_OUT"
debugfs -R "rdump / $ODM_OUT" "$ODM_RAW" >/dev/null 2>&1 || true
rm -rf "$VENDOR_OUT/lost+found" "$ODM_OUT/lost+found"

# --- vintf manifests ---
echo "[*] extracting VINTF manifests"
mkdir -p "$ROOT/vintf/vendor" "$ROOT/vintf/odm"
debugfs -R "dump /etc/vintf/manifest.xml $ROOT/vintf/vendor/manifest.xml" "$VENDOR_RAW" >/dev/null 2>&1 || true
debugfs -R "dump /etc/vintf/compatibility_matrix.xml $ROOT/vintf/vendor/compatibility_matrix.xml" "$VENDOR_RAW" >/dev/null 2>&1 || true
debugfs -R "dump /etc/vintf/manifest.xml $ROOT/vintf/odm/manifest.xml" "$ODM_RAW" >/dev/null 2>&1 || true
rm -f "$WORK/VENDOR.img" "$WORK/VENDOR_raw.img" "$WORK/ODM.img" "$WORK/ODM_raw.img"

# --- stock camera app (PRODUCT:/app/HwCamera2/HwCamera2.apk) ---
PRODUCT_RAW="$(raw PRODUCT)"
echo "[*] extracting stock camera app from PRODUCT"
mkdir -p "$ROOT/system/app/HwCamera2"
debugfs -R "dump /app/HwCamera2/HwCamera2.apk $ROOT/system/app/HwCamera2/HwCamera2.apk" "$PRODUCT_RAW" >/dev/null 2>&1 || true
if [ -s "$ROOT/system/app/HwCamera2/HwCamera2.apk" ]; then
    echo "    HwCamera2.apk: $(du -h "$ROOT/system/app/HwCamera2/HwCamera2.apk" | cut -f1)"
else
    echo "    WARN: HwCamera2.apk not found in PRODUCT" >&2
    rmdir "$ROOT/system/app/HwCamera2" 2>/dev/null || true
fi
rm -f "$WORK/PRODUCT.img" "$WORK/PRODUCT_raw.img"

# --- EMUI camera libs + framework jar (SYSTEM:/system/...) ---
SYSTEM_RAW="$(raw SYSTEM)"
echo "[*] extracting EMUI camera libs and hwpostcamera.jar from SYSTEM"
mkdir -p "$ROOT/system/lib" "$ROOT/system/lib64" "$ROOT/system/framework"
for l in "${CAMERA_LIBS[@]}"; do
    debugfs -R "dump /system/lib/$l $ROOT/system/lib/$l" "$SYSTEM_RAW" >/dev/null 2>&1 || true
    [ -s "$ROOT/system/lib/$l" ] || rm -f "$ROOT/system/lib/$l"
    debugfs -R "dump /system/lib64/$l $ROOT/system/lib64/$l" "$SYSTEM_RAW" >/dev/null 2>&1 || true
    [ -s "$ROOT/system/lib64/$l" ] || rm -f "$ROOT/system/lib64/$l"
done
debugfs -R "dump /system/framework/hwpostcamera.jar $ROOT/system/framework/hwpostcamera.jar" "$SYSTEM_RAW" >/dev/null 2>&1 || true
[ -s "$ROOT/system/framework/hwpostcamera.jar" ] || { echo "    WARN: hwpostcamera.jar not found" >&2; rm -f "$ROOT/system/framework/hwpostcamera.jar"; }
rm -f "$WORK/SYSTEM.img" "$WORK/SYSTEM_raw.img"

# --- rc overrides ---
echo "[*] applying vendor rc overrides"
OVR="$ROOT/overrides"
if [ -d "$OVR" ]; then
    for p in "$OVR"/*.patch; do
        [ -e "$p" ] || continue
        if patch -p1 -d "$ROOT/proprietary" --forward --batch < "$p" >/dev/null 2>&1; then
            echo "    applied $(basename "$p")"
        else
            echo "    FAILED $(basename "$p")" >&2
        fi
    done
fi

echo "[*] done"
echo "    vendor files: $(find "$VENDOR_OUT" -type f | wc -l)"
echo "    odm files:    $(find "$ODM_OUT" -type f | wc -l)"
echo "    camera libs:  $(find "$ROOT/system/lib" "$ROOT/system/lib64" -name '*.so' 2>/dev/null | wc -l)"
echo "    camera app:   $([ -f "$ROOT/system/app/HwCamera2/HwCamera2.apk" ] && echo yes || echo no)"
echo "    all extracted files stay local (gitignored)"
