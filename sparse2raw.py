#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Android sparse image -> raw ext4 image（纯 Python，无外部依赖）。

用法: python3 sparse2raw.py <input.img> <output.img>
如果输入本身不是 sparse（没有 0xed26ff3a 魔数），直接原样复制。
"""
import shutil
import struct
import sys

SPARSE_MAGIC = 0xED26FF3A
CHUNK_RAW = 0xCAC1
CHUNK_FILL = 0xCAC2
CHUNK_DONT_CARE = 0xCAC3
CHUNK_CRC32 = 0xCAC4


def main():
    if len(sys.argv) != 3:
        sys.exit("usage: sparse2raw.py <input.img> <output.img>")
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, "rb") as f:
        head = f.read(28)
        if len(head) < 28 or struct.unpack_from("<I", head, 0)[0] != SPARSE_MAGIC:
            print("not a sparse image, copying as-is")
            shutil.copyfile(src, dst)
            return
        (_, _, _, file_hdr_sz, chunk_hdr_sz, blk_sz,
         total_blks, total_chunks, _) = struct.unpack("<IHHHHIIII", head[:28])
        f.seek(file_hdr_sz)
        print("sparse: blk=%d total_blks=%d chunks=%d" % (blk_sz, total_blks, total_chunks))
        with open(dst, "wb") as g:
            for i in range(total_chunks):
                ch = f.read(chunk_hdr_sz)
                if len(ch) < chunk_hdr_sz:
                    sys.exit("truncated chunk header at %d" % i)
                ctype, _, chunk_sz, total_sz = struct.unpack_from("<HHII", ch, 0)
                data_sz = total_sz - chunk_hdr_sz
                nbytes = chunk_sz * blk_sz
                if ctype == CHUNK_RAW:
                    left = nbytes
                    while left > 0:
                        buf = f.read(min(4 * 1024 * 1024, left))
                        if not buf:
                            sys.exit("truncated raw chunk at %d" % i)
                        g.write(buf)
                        left -= len(buf)
                elif ctype == CHUNK_FILL:
                    pat = f.read(4)
                    g.write((pat * ((nbytes + 3) // 4))[:nbytes])
                    # 跳过 chunk 里除 pattern 以外的填充
                    if data_sz > 4:
                        f.seek(data_sz - 4, 1)
                elif ctype == CHUNK_DONT_CARE:
                    g.write(b"\x00" * nbytes)
                elif ctype == CHUNK_CRC32:
                    f.seek(data_sz, 1)
                else:
                    sys.exit("unknown chunk type 0x%x at %d" % (ctype, i))
    print("done:", dst)


if __name__ == "__main__":
    main()
