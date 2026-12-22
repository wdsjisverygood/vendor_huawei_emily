#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    vendor/huawei/emily

PRODUCT_PACKAGES += \
    libril

$(call inherit-product, vendor/huawei/emily/emily-vendor-blobs.mk)

# VINTF manifests (Android 13 forbids copying them via PRODUCT_COPY_FILES)
ODM_MANIFEST_FILES += vendor/huawei/emily/vintf/odm/manifest.xml
DEVICE_MANIFEST_FILE += vendor/huawei/emily/vintf/vendor/manifest.xml
DEVICE_MATRIX_FILE := vendor/huawei/emily/vintf/vendor/compatibility_matrix.xml
