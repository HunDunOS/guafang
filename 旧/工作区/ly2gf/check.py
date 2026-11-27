#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""check.py —— 一步跑完「A vs B」对拍

A = stage0(gfx_new.exe) 编译 bootstrap.gf 得到的汇编
B = gfx2（由 A 生成的可执行体）编译同一份 bootstrap.gf 得到的汇编
自举完成的判据就是 A 与 B 逐字节相同。

用法：python check.py [--verbose]
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "lic-fix", "liuyao", "bootstrap.gf")
GFX = os.path.join(HERE, "..", "lic-fix", "gfx_new.exe")
BUILD = os.path.join(HERE, "build")
A = os.path.join(BUILD, "A.s")
B = os.path.join(BUILD, "B.s")


def sh(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True,
                          encoding="utf-8", errors="replace", **kw)


def split_funcs(path):
    d = {}
    cur = None
    buf = []
    for ln in open(path, encoding="utf-8", errors="replace"):
        m = re.match(r"^(fn_[A-Za-z0-9_]+):", ln)
        if m:
            if cur:
                d[cur] = buf
            cur = m.group(1)
            buf = []
        elif cur is not None:
            buf.append(ln.rstrip("\n"))
    if cur:
        d[cur] = buf
    return d


def main():
    verbose = "--verbose" in sys.argv
    r = sh([GFX, SRC, "-c", "-nx", "-o", A])
    if not os.path.exists(A):
        print("A 生成失败：", (r.stdout or "") + (r.stderr or ""))
        return 1
    head = (r.stdout or "").strip().split("\n")[0]
    r = sh([GFX, SRC, "-c", "-nx", "-obj", "-o", os.path.join(BUILD, "g2.obj")])
    if r.returncode != 0:
        print("gfx2 编译失败：", (r.stdout or "") + (r.stderr or ""))
        return 1
    env = dict(os.environ, GFARG=os.path.abspath(SRC))
    r = sh([sys.executable, os.path.join(BUILD, "runb.py"), os.path.join(BUILD, "g2.obj")],
           cwd=BUILD, env=env, timeout=300)
    produced = os.path.join(BUILD, "新清单999.txt")
    if not os.path.exists(produced):
        print("gfx2 运行没出产物：", (r.stdout or "")[-400:], (r.stderr or "")[-400:])
        return 1
    os.replace(produced, B)
    print(head)

    da, db = split_funcs(A), split_funcs(B)
    only_a = sorted(set(da) - set(db))
    only_b = sorted(set(db) - set(da))
    same = [f for f in da if f in db and da[f] == db[f]]
    print("A 函数 %d / B 函数 %d ／ 逐行一致 %d" % (len(da), len(db), len(same)))
    if only_a:
        print("A 有 B 无：", only_a)
    if only_b:
        print("B 有 A 无：", only_b)
    rows = [(f, len(da.get(f, [])), len(db.get(f, []))) for f in sorted(set(da) | set(db))]
    bad = [x for x in rows if x[0] in only_a or x[0] in only_b
           or len(da.get(x[0], [])) != len(db.get(x[0], [])) or da.get(x[0]) != db.get(x[0])]
    if bad:
        print("%-14s %6s %6s %6s" % ("函数", "A行", "B行", "差"))
        for f, la, lb in bad:
            print("%-14s %6d %6d %+6d" % (f, la, lb, lb - la))
    ta = open(A, encoding="utf-8", errors="replace").read()
    tb = open(B, encoding="utf-8", errors="replace").read()
    la = ta.split("\n")
    lb = tb.split("\n")
    import difflib
    nd = sum(1 for _ in difflib.unified_diff(la, lb, lineterm="", n=0))
    print("总行数 A=%d B=%d ／ diff 行 %d" % (len(la), len(lb), nd))
    if ta == tb:
        print("★ A == B：自举不动点达成")
        return 0
    print("A != B")
    if verbose:
        for f, _, _ in bad[:2]:
            print("\n=== 差异样例：%s ===" % f)
            for l in list(difflib.unified_diff(da.get(f, []), db.get(f, []),
                                               "A", "B", lineterm="", n=2))[:60]:
                print(l)
    return 1


if __name__ == "__main__":
    sys.exit(main())
