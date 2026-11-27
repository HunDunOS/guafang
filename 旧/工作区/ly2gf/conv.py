# -*- coding: utf-8 -*-
"""六爻 .ly -> 卦方 .gf 转换器

按 gfx.c 预处理口径处理标点：
  1. 00 注释：不在串内、且前一字符不是标识符字符时，到行尾原样保留。
  2. 03 开双引号；旧方言里 04（顿号）也能收尾，卦方只认 03 —— 串内的 04 一律改成 03。
  3. 01-09 标点编码原样透传（两代一致）。
  4. 宿主符号改名：_rt_puts/putc/puti/slurp -> 卦方内建名。
其余语法（tt/tz/ts/tf/th/ht/zz/lr/ll/lz/ls/zt/fh/...）两代一致，不动。
"""
import os
import sys

RENAME = [
    ("_rt_puts", "写串"),
    ("_rt_puti", "写数"),
    ("_rt_putc", "写字节"),
    ("_rt_slurp", "读文件"),
]


def is_idc(ch):
    return ch.isalnum() or ch == "_" or ord(ch) >= 128


def convert(text):
    out = []
    i, n = 0, len(text)
    in_str = False
    last_id = False
    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if not in_str and ch == "0" and nxt == "0" and not last_id:
            j = text.find("\n", i)
            if j < 0:
                j = n
            out.append(text[i:j])
            i = j
            continue
        if ch == "0" and nxt == "3" and (in_str or not last_id):
            out.append('"')
            in_str = not in_str
            i += 2
            last_id = False
            continue
        if in_str and ch == "0" and nxt == "4":
            out.append('"')
            in_str = False
            i += 2
            last_id = False
            continue
        if not in_str and ch == "0" and nxt in "123456789" and not last_id:
            out.append(ch + nxt)
            i += 2
            last_id = False
            continue
        out.append(ch)
        last_id = is_idc(ch) and not in_str
        i += 1
    res = "".join(out)
    for a, b in RENAME:
        res = res.replace(a, b)
    return res


def main():
    src, dst = sys.argv[1], sys.argv[2]
    cnt = 0
    for root, _, files in os.walk(src):
        for fn in files:
            if not fn.endswith(".ly") or ".bin." in fn:
                continue
            p = os.path.join(root, fn)
            rel = os.path.relpath(p, src)[:-3] + ".gf"
            q = os.path.join(dst, rel)
            os.makedirs(os.path.dirname(q), exist_ok=True)
            with open(p, encoding="utf-8") as f:
                text = f.read()
            with open(q, "w", encoding="utf-8", newline="\n") as f:
                f.write(convert(text))
            cnt += 1
    print("转换完成：%d 个" % cnt)


if __name__ == "__main__":
    main()
