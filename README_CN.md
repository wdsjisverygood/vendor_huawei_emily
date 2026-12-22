# 华为 P20 (emily) Pixel Experience 13 vendor 树

[English](README.md)

华为 P20 国行（EML-AL00，代号 emily，麒麟 970）的 vendor 树，底包 EMUI 9.1.0.312。
放到源码树的 `vendor/huawei/emily/`。

**本仓库不含任何 blob**，只有 makefile、脚本和 blob 路径清单。所有闭源文件只留在你本地，
用 `extract-files.sh` 从你自己合法拥有的 EMUI 9.1.0.312 固件里提取。

## 目录内容

```
Android.bp              预编译模块定义（libril）
emily-vendor.mk         vendor makefile 入口（soong namespace、VINTF 清单）
emily-vendor-blobs.mk   把 proprietary/ 映射进 PRODUCT_COPY_FILES
overrides/              对提取出来的 vendor rc 文件打的小补丁
extract-files.sh        从本地固件提取全部 blob（vendor/odm + 相机 + 原厂相机 App）
extract_update_app.py   解析 UPDATE.APP，取出 VENDOR / ODM / PRODUCT / SYSTEM 镜像
sparse2raw.py           sparse 镜像转 raw
setup-makefiles.sh      检查提取结果和静态 makefile 是否就绪
proprietary-files.txt   提取后应得到的 vendor / odm blob 路径清单
```

`proprietary/`、`vintf/`、`system/` 由提取脚本生成，都在 `.gitignore` 里。

## 提取 blob

需要 EMUI 9.1.0.312 国行 EML-AL00 的 `update_full_base.zip`（或包含 `UPDATE.APP` 的目录），
请自己从官方渠道获取。脚本不会联网下载，也不含任何华为代码或 blob 数据。

```bash
./extract-files.sh /path/to/update_full_base.zip
```

依赖 `python3`、`unzip`、`debugfs`（e2fsprogs）、`patch`，运行期间 `.extract_work/` 需要约
6GB 空间（raw 镜像用完即删）。本地生成：

```
proprietary/vendor, proprietary/odm   全部 vendor / odm blob（含相机）
vintf/                                VINTF 清单
system/app/HwCamera2/HwCamera2.apk    原厂相机 App（来自 PRODUCT）
system/lib, system/lib64              EMUI 相机 / 滤镜系统库（来自 SYSTEM）
system/framework/hwpostcamera.jar     相机 framework jar（来自 SYSTEM）
```

提取完跑一下 `./setup-makefiles.sh` 确认文件都在。

## 编译

1. 把本仓库放到 PE13 源码树的 `vendor/huawei/emily/`，设备树放到 `device/huawei/emily/`。
2. 在 `vendor/huawei/emily/` 里执行 `./extract-files.sh /path/to/update_full_base.zip`。
3. `lunch aosp_emily-userdebug && m bacon`。

## 相机

提取出的相机文件只留在本地（已 gitignore）。默认构建只用 AOSP 标准相机声明；要启用华为相机
HAL，请在设备树里打上 `patches/camera_hal_emui9.patch` 并用 `EMILY_INCLUDE_CAMERA=true` 编译。

## 版权与许可

- 本仓库的 makefile、`Android.bp`、脚本和补丁为 Apache-2.0（见 `LICENSE`）。
- `extract-files.sh` 提取出来的 blob 来自华为 EMUI 9.1.0.312 固件，版权归华为；仅限在你自己的
  设备上做个人兼容测试，禁止商用、不提供担保、请勿再分发。
- 非官方个人移植，与华为、Google、Pixel Experience 均无关联。

## 相关仓库

- 设备树：https://github.com/wdsjisverygood/device_huawei_emily
- 内核（4.9.148，BakaSU + SUSFS）：https://github.com/wdsjisverygood/BakaSU-for-Kirin-970
