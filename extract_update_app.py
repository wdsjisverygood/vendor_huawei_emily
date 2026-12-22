#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""从华为 UPDATE.APP 提取分区镜像（EMUI 9 格式）。

偏移表是在 EML-AL00 EMUI 9.1.0.312 的 update_full_base/UPDATE.APP 上实测得到的，
换别的固件版本时偏移可能不一样，请先用不带名字的方式运行确认条目。

用法:
    python3 extract_update_app.py <UPDATE.APP> [outdir] [NAME1 NAME2 ...]
不指定 outdir 时只列出条目。
"""
import os
import struct
import sys

MAGIC = bytes.fromhex("55aa5aa5")

# EMUI 9.1.0.312 (EML-AL00) 实测偏移
KNOWN = [
    (0x5c, "SHA256RSA"), (0x1c0, "CRC"), (0x5218c, "BASE_VERLIST"), (0x52290, "BASE_VER"),
    (0x52304, "PACKAGE_TYPE"), (0x52378, "HISIUFS_GPT"), (0x8343c, "XLOADER"),
    (0xaf4f8, "FASTBOOT"), (0x432e64, "DTS"), (0x1804e68, "DTO"), (0x1b57c30, "VECTOR"),
    (0x1c81828, "FW_LPM3"), (0x1cb897c, "HHEE"), (0x1cc9a44, "TEEOS"),
    (0x1fe84a4, "TRUSTFIRMWARE"), (0x20154a0, "SENSORHUB"), (0x227d0d4, "FW_HIFI"),
    (0x282abd0, "KERNEL"), (0x402dc34, "VBMETA"), (0x4030c9c, "MODEMNVM_UPDATE"),
    (0x47e704c, "MODEMNVM_CUST"), (0x4928a58, "RECOVERY_RAMDISK"), (0x692cabc, "RECOVERY_VENDOR"),
    (0x792eb20, "RECOVERY_VBMETA"), (0x7930748, "ERECOVERY_KERNEL"), (0x91337ac, "ERECOVERY_RAMDIS"),
    (0xb137810, "ERECOVERY_VENDOR"), (0xc139874, "ERECOVERY_VBMETA"), (0xc13b49c, "ENG_VENDOR"),
    (0xcd3cd00, "ENG_SYSTEM"), (0xd93e564, "HDCP"), (0xd974834, "CACHE"),
    (0xd98793c, "SYSTEM"), (0xe39246f0, "CUST"), (0xe7662c60, "ISP_FIRMWARE"),
    (0xe8004d84, "MODEM_FW"), (0xeb80bde8, "HISEE_IMG"), (0xeb89bf5c, "HISEE_FS"),
    (0xeb8aa070, "VENDOR"), (0x11e529a2c, "ODM"), (0x125452998, "PRODUCT"),
    (0x147853dd8, "PATCH"),
]


def read_entry(f, off):
    f.seek(off)
    d = f.read(0x80)
    if len(d) < 0x80 or d[:4] != MAGIC:
        return None
    ps = struct.unpack_from("<I", d, 4)[0]
    ds = struct.unpack_from("<I", d, 24)[0]
    name = d[60:76].split(b"\x00")[0].decode("latin1")
    return name, ps, ds


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    app = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else None
    want = set(sys.argv[3:]) if len(sys.argv) > 3 else None

    with open(app, "rb") as f:
        if out is None:
            for off, nm in KNOWN:
                e = read_entry(f, off)
                if e:
                    print("%-18s off=0x%-10x name=%s size=%d" % (nm, off, e[0], e[2]))
            return

        os.makedirs(out, exist_ok=True)
        for off, nm in KNOWN:
            if want and nm not in want:
                continue
            e = read_entry(f, off)
            if not e:
                print("skip (bad magic):", nm)
                continue
            name, ps, ds = e
            outp = os.path.join(out, name + ".img")
            print("extracting %s -> %s (%d bytes)" % (name, outp, ds), flush=True)
            f.seek(off + ps)
            left = ds
            with open(outp, "wb") as g:
                while left > 0:
                    chunk = f.read(min(8 * 1024 * 1024, left))
                    if not chunk:
                        break
                    g.write(chunk)
                    left -= len(chunk)
            print("  done", os.path.getsize(outp), flush=True)


if __name__ == "__main__":
    main()
