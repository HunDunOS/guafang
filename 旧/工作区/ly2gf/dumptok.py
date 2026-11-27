#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""dumptok.py —— 按 gfx.c 的「还原数字标点」规则在原始字节上切 token。

关键规则（照 gfx.c 的 还原数字标点 + lex 逐条对照）：
  · 空白（空格/制表/回车）分隔；换行不入 token
  · 00 = 注释，**前提是不在字符串里**（串内 00 只是内容）
  · 03 成对定界字符串，串内的空格、括号、逗号都不切；收尾的 03 属于该 token
    例：wstr 01 03mov rax, 003 02  →  token 是 '03mov rax, 003'（整段，含两端 03）
  · 非串内时 [ 与 ] 各自单独成 token（gfx 里是 a7/a8 两个标点）
  · 其余按空白切开

与 gfx 的差别只在「不还原标点」：bootstrap 是在原始字节上直接切，01/02/09 这些
本身就是两字符 token，编号体系与 gfx 的 -lex 不同（14514 vs 17209），不能混用。
"""
import sys


def isws(c):
    return c in (32, 9, 10, 13)


def tokenize(data):
    toks = []
    i = 0
    n = len(data)
    while i < n:
        while i < n and isws(data[i]):
            i += 1
        if i >= n:
            break
        # 00 注释（不在串里；此处必在 token 边界，前面只有空白）
        if data[i] == 48 and i + 1 < n and data[i + 1] == 48:
            while i < n and data[i] != 10:
                i += 1
            continue
        start = i
        # 03 字符串：整段吃到一个 token 里
        if data[i] == 48 and i + 1 < n and data[i + 1] == 51:
            i += 2
            while i < n:
                if data[i] == 48 and i + 1 < n and data[i + 1] == 51:
                    i += 2
                    break
                i += 1
            toks.append((start, i - start))
            continue
        # 普通 token
        while i < n:
            c = data[i]
            if isws(c):
                break
            if c == 91 or c == 93:          # [ ]
                if i == start:
                    i += 1
                break
            # 非串内遇到 03 就断开（正常源码里不会出现，保险）
            if c == 48 and i + 1 < n and data[i + 1] == 51 and i > start:
                break
            i += 1
        toks.append((start, i - start))
    return toks


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    path = sys.argv[1]
    data = open(path, "rb").read()
    toks = tokenize(data)
    print("字节数 = %d" % len(data))
    print("cnt    = %d" % len(toks))
    if len(sys.argv) >= 3:
        with open(sys.argv[2], "w", encoding="utf-8", newline="\n") as f:
            for k, (s, L) in enumerate(toks):
                f.write("%d\t%d\t%d\t%s\n" % (k, s, L, data[s:s + L].decode("utf-8", "replace")))
        print("已落盘 -> %s" % sys.argv[2])
    else:
        for k in range(min(len(toks), 30)):
            s, L = toks[k]
            print("%d\t%d\t%s" % (k, L, data[s:s + L].decode("utf-8", "replace")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
