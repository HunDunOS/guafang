#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""fullcheck.py —— 全语言追平进度表

对仓库里每个 .gf（测试/、tests/、学/），分别用
    A = stage0(gfx_new.exe)  -c -nx
    B = gfx2（由 A 编译出的编译器）
编译同一份源码，比较产物是否逐字节相同。

用法：
    python fullcheck.py            # 汇总表，按差异从小到大
    python fullcheck.py 简单测试   # 只看某个程序，打印差异
"""
import difflib
import glob
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..", "lic-fix", "liuyao")
GFX = os.path.join(HERE, "..", "lic-fix", "gfx_new.exe")
BUILD = os.path.join(HERE, "build")
OUT = os.path.join(BUILD, "full")
OBJ = os.path.join(BUILD, "g2.obj")


def collect():
    pats = ["测试/*.gf", "tests/*.gf", "学/*/*.gf"]
    files = []
    for p in pats:
        files += glob.glob(os.path.join(REPO, p))
    return sorted(set(files))


def one(path):
    name = os.path.basename(path)[:-3]
    os.makedirs(OUT, exist_ok=True)
    a = os.path.join(OUT, name + ".A.s")
    b = os.path.join(OUT, name + ".B.s")
    r = subprocess.run([GFX, path, "-c", "-nx", "-o", a],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    if not os.path.exists(a):
        return name, None, None, "gfx 编译失败：" + (r.stdout or r.stderr or "").strip()[:60]
    txt = os.path.join(BUILD, "新清单999.txt")
    if os.path.exists(txt):
        os.remove(txt)
    env = dict(os.environ, GFARG=os.path.abspath(path))
    rr = subprocess.run([sys.executable, os.path.join(BUILD, "runb.py"), OBJ],
                        env=env, cwd=BUILD, capture_output=True, timeout=300, text=True,
                        encoding="utf-8", errors="replace")
    if not os.path.exists(txt):
        return name, None, None, "gfx2 无产物：" + (rr.stdout or rr.stderr or "").strip()[:80]
    os.replace(txt, b)
    return name, a, b, None


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else None
    rows = []
    for f in collect():
        name, a, b, err = one(f)
        if only and only not in name:
            continue
        if err:
            rows.append((999999, name, "失败", err))
            continue
        ta = open(a, encoding="utf-8", errors="replace").read()
        tb = open(b, encoding="utf-8", errors="replace").read()
        if ta == tb:
            rows.append((0, name, "一致", ""))
            continue
        miss = extra = 0
        for l in difflib.unified_diff(ta.split("\n"), tb.split("\n"), lineterm="", n=0):
            if l.startswith("-") and not l.startswith("---"):
                miss += 1
            elif l.startswith("+") and not l.startswith("+++"):
                extra += 1
        judge = "只缺 %d" % miss if extra == 0 else ("多出 %d" % extra if miss == 0
                                                     else "缺 %d / 多 %d" % (miss, extra))
        rows.append((miss + extra, name, judge, ""))
        if only:
            for l in list(difflib.unified_diff(ta.split("\n"), tb.split("\n"),
                                               "gfx", "gfx2", lineterm="", n=1))[:80]:
                print(l)
    rows.sort()
    same = sum(1 for r in rows if r[2] == "一致")
    print("%-22s %-18s %s" % ("程序", "状态", "备注"))
    for _, name, judge, note in rows:
        print("%-22s %-18s %s" % (name, judge, note))
    print("\n一致 %d / %d" % (same, len(rows)))
    return 0 if same == len(rows) else 1


if __name__ == "__main__":
    sys.exit(main())
