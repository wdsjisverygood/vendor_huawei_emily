#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# EMUI 9.1.0.312 (EML) base blobs
#
# 默认包含 EMUI9 相机 HAL / blob（不预装原厂相机 APK）。
# 若要完全剔除相机 blob，传 EMILY_INCLUDE_CAMERA=false（BoardConfig.mk 或环境变量）。
EMILY_INCLUDE_CAMERA ?= false

EMILY_CAMERA_RE := (^|/)(camera|etc/camera)|hicam|hwcam|CameraDaemon|CameraFactory|camcfgsvr|camera\.cfgsvr|camResource|camresource|vircamera|libcam|/cam/|torch|android\.hardware\.camera

ifeq ($(EMILY_INCLUDE_CAMERA),true)
EMILY_VENDOR_BLOBS := $(call find-copy-subdir-files,*,vendor/huawei/emily/proprietary/vendor/,vendor/)
EMILY_ODM_BLOBS := $(call find-copy-subdir-files,*,vendor/huawei/emily/proprietary/odm/,odm/)
else
EMILY_VENDOR_BLOBS := $(shell cd vendor/huawei/emily/proprietary && find vendor -type f | grep -v -E '$(EMILY_CAMERA_RE)' | awk '{print "vendor/huawei/emily/proprietary/"$$0":"$$0}')
EMILY_ODM_BLOBS := $(shell cd vendor/huawei/emily/proprietary && find odm -type f | grep -v -E '$(EMILY_CAMERA_RE)' | awk '{print "vendor/huawei/emily/proprietary/"$$0":"$$0}')
endif

PRODUCT_COPY_FILES += $(EMILY_VENDOR_BLOBS) $(EMILY_ODM_BLOBS)
