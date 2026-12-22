# Vendor tree for Huawei P20 (emily) on Pixel Experience 13

[中文](README_CN.md)

Vendor tree for the Huawei P20 China variant (EML-AL00, codename emily, Kirin 970), base
firmware EMUI 9.1.0.312. Goes to `vendor/huawei/emily/` in the source tree.

**This repository contains no blobs at all** — only makefiles, scripts and a blob path list.
Everything proprietary stays on your machine and is extracted from firmware you already own
with `extract-files.sh`.

## Contents

```
Android.bp              prebuilt module definitions (libril)
emily-vendor.mk         vendor makefile entry (soong namespace, VINTF manifests)
emily-vendor-blobs.mk   maps proprietary/ into PRODUCT_COPY_FILES
overrides/              small patches applied to extracted vendor rc files
extract-files.sh        extracts ALL blobs (vendor/odm + camera + stock camera app) locally
extract_update_app.py   parses UPDATE.APP and pulls VENDOR / ODM / PRODUCT / SYSTEM images
sparse2raw.py           converts sparse images to raw
setup-makefiles.sh      checks that the extracted blobs / static makefiles are in place
proprietary-files.txt   list of the vendor / odm blobs the extraction produces
```

`proprietary/`, `vintf/` and `system/` are created by the extraction script and are gitignored.

## Extracting the blobs

You need your own EMUI 9.1.0.312 EML-AL00 `update_full_base.zip` (or a directory containing
`UPDATE.APP`) from official channels. Nothing is downloaded automatically and the script
contains no Huawei code or blob data.

```bash
./extract-files.sh /path/to/update_full_base.zip
```

It needs `python3`, `unzip`, `debugfs` (e2fsprogs) and `patch`, plus about 6 GB of free disk
in `.extract_work/` while running (raw images are removed afterwards). What it produces
locally:

```
proprietary/vendor, proprietary/odm   all vendor / odm blobs (incl. camera)
vintf/                                VINTF manifests
system/app/HwCamera2/HwCamera2.apk    stock camera app (from PRODUCT)
system/lib, system/lib64              EMUI camera / filter libs (from SYSTEM)
system/framework/hwpostcamera.jar     camera framework jar (from SYSTEM)
```

Then run `./setup-makefiles.sh` to verify everything is in place.

## Building

1. Put this repo at `vendor/huawei/emily/` and the device tree at `device/huawei/emily/` in the
   Pixel Experience 13 source tree.
2. `./extract-files.sh /path/to/update_full_base.zip` (from `vendor/huawei/emily/`).
3. `lunch aosp_emily-userdebug && m bacon`.

## Camera

The extracted camera files are kept local and gitignored. The default build only uses the
AOSP standard camera declarations; to enable the Huawei camera HAL apply
`patches/camera_hal_emui9.patch` in the device tree and build with `EMILY_INCLUDE_CAMERA=true`.

## Copyright and licensing

- Makefiles, `Android.bp`, scripts and patches in this repository are Apache-2.0 (see
  `LICENSE`).
- The blobs extracted by `extract-files.sh` come from Huawei's EMUI 9.1.0.312 firmware and
  remain the property of Huawei. They are for personal compatibility testing on your own device
  only — no commercial use, no warranty, do not redistribute them.
- Unofficial personal port, not affiliated with Huawei, Google or Pixel Experience.

## Related repositories

- Device tree: https://github.com/wdsjisverygood/device_huawei_emily
- Kernel (4.9.148, BakaSU + SUSFS): https://github.com/wdsjisverygood/BakaSU-for-Kirin-970
