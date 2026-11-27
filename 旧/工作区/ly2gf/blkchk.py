#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""blkchk.py —— 检查每个 tt 函数体里 08/09 是否配平，并指出第一个不平的函数。

08 = { ，09 = } ，只在 token 层计数即可（内联写法 lr c 08 ... 09 也算）。
"""
import sys
from dumptok import tokenize


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "../lic-fix/liuyao/bootstrap.gf"
    data = open(path, "rb").read()
    toks = [data[s:s + L].decode("utf-8", "replace") for s, L in tokenize(data)]
    depth = 0
    fn = None
    fn_start = None
    bad = 0
    for idx, t in enumerate(toks):
        if depth == 0 and t == "tt":
            fn = toks[idx + 1] if idx + 1 < len(toks) else "?"
            fn_start = idx
        if t == "08":
            depth += 1
        elif t == "09":
            depth -= 1
            if depth < 0:
                print("多余的 09：函数 %s 附近 token %d" % (fn, idx))
                bad += 1
                depth = 0
    if depth != 0:
        print("全局未配平：最后 depth = %d（函数 %s 未闭合）" % (depth, fn))
        bad += 1
    if not bad:
        print("08/09 全部配平，函数数 =", sum(1 for i, t in enumerate(toks) if t == "tt"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
