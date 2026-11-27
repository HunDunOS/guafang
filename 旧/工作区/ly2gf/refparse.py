#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""refparse.py —— 卦方语句切分的参考实现（只算 token 区间，不生成代码）

用途：给出「每条顶层语句的起止 token 下标」作为标准答案，用来对拍 bootstrap.gf
自己算出来的推进序列（#K 追踪），一次列出所有偏差。

语句形态（bootstrap.gf 里实际出现的）：
  ts 名 = 表达式
  tz 名 = 表达式
  tf 名 [ 数字 ]
  tt 名 01 参数… 02 08
  ll <条件> 08      /  ll 08
  lr <条件> 08      /  lh <条件> 08  /  lz <条件> 08
  ls / Zn / Zb / 08 / 09
  zz <表达式>
  zt 名 01 参数… 02
  名 = 表达式
  名 01 参数… 02            （调用）
  名 [ 下标 ] = 表达式      （数组赋值）
"""
import sys

OPS = {"ht", "hz", "hh", "hl", "hf", "hs", "hr", "hd", "dh", "dl",
       "==", "!=", "<", ">", "<=", ">=", "&", "|", "^"}

# 后面必须跟括号的内建（取栈指针 fr 不带括号）
BUILTIN_PAREN = {
    "fh", "head", "gettok", "getlen", "bytes", "lookup", "eval", "putb", "putw",
    "putc", "puts", "puti", "rdfile", "rdbuf", "fsize", "wrfile", "slurp",
    "smeq", "sametok", "tokis", "twoop", "pl", "mgl", "regstr", "regglob",
    "defname", "isname", "isws", "hex2", "findall", "str2num", "getb", "wstr",
    "wnum", "write_file",
}

KEYWORD_NOPAREN = {"ls", "Zn", "Zb", "08", "09", "fr", "zz"}


class P:
    def __init__(self, toks):
        self.t = toks
        self.n = len(toks)

    def at(self, k):
        return self.t[k] if 0 <= k < self.n else None

    def match_close(self, k, open_t, close_t):
        """k 指向开括号，返回配对闭括号之后的下标"""
        depth = 0
        while k < self.n:
            if self.t[k] == open_t:
                depth += 1
            elif self.t[k] == close_t:
                depth -= 1
                if depth == 0:
                    return k + 1
            k += 1
        raise ValueError("括号不配对，起点 %d" % k)

    def paren(self, k):
        return self.match_close(k, "01", "02")

    def bracket(self, k):
        return self.match_close(k, "[", "]")

    def atom_end(self, k):
        if k >= self.n:
            raise ValueError("表达式越界")
        t = self.t[k]
        if t == "01":
            return self.paren(k)
        if t == "fr":
            return k + 1
        # 内建 / 用户函数：名 01 … 02
        if t in BUILTIN_PAREN or k + 1 < self.n and self.t[k + 1] == "01":
            return self.paren(k + 1)
        # 数组下标：名 [ 下标 ]
        if k + 1 < self.n and self.t[k + 1] == "[":
            e = self.bracket(k + 1)
            # 下标后面可能还有 [ ] 链
            while e < self.n and self.t[e] == "[":
                e = self.bracket(e)
            return e
        return k + 1

    def expr_end(self, k):
        e = self.atom_end(k)
        while e < self.n and self.t[e] in OPS:
            e = self.atom_end(e + 1)
        return e

    def until_tok(self, k, want):
        """从 k 起找深度 0 的 want（跳过括号内）"""
        while k < self.n:
            t = self.t[k]
            if t == "01":
                k = self.paren(k)
                continue
            if t == "[":
                k = self.bracket(k)
                continue
            if t == want:
                return k + 1
            k += 1
        raise ValueError("找不到 %r（从 %d 起）" % (want, k))

    def stmt_end(self, k):
        t = self.t[k]
        if t in ("ts", "tz"):
            return self.expr_end(k + 3)
        if t == "tf":
            return self.bracket(k + 2)
        if t == "tt":
            # 参数表里不会有括号，直接扫到 02，再跳过 08
            e = k + 1
            while e < self.n and self.t[e] != "02":
                e += 1
            if e >= self.n:
                raise ValueError("tt 头没有 02")
            return e + 1   # 止于 02 之后；后面的 08 单独成句
        if t in ("ll", "lr", "lh", "lz"):
            # 08 必须单独成为一条语句（深度栈靠它 +1），所以止于 08 之前
            return self.until_tok(k + 1, "08") - 1
        if t in ("ls", "Zn", "Zb", "08", "09"):
            return k + 1
        if t == "zz":
            if self.at(k + 1) in ("09", "08", None):
                return k + 1
            return self.expr_end(k + 1)
        if t == "zt":
            return self.paren(k + 2)
        # 名字打头
        if self.at(k + 1) == "=":
            return self.expr_end(k + 2)
        e = self.atom_end(k)
        if self.at(e) == "=":
            return self.expr_end(e + 1)
        return e


def load_tokens(path):
    toks = []
    for line in open(path, encoding="utf-8"):
        p = line.rstrip("\n").split("\t", 3)
        if len(p) == 4:
            toks.append(p[3])
    return toks


def main():
    tk = sys.argv[1] if len(sys.argv) > 1 else "tk.txt"
    toks = load_tokens(tk)
    p = P(toks)
    stmts = []
    k = 0
    while k < len(toks):
        try:
            e = p.stmt_end(k)
        except ValueError as ex:
            print("解析失败 k=%d %r: %s" % (k, toks[k], ex))
            print("  上下文:", " ".join(toks[max(0, k - 2):k + 8]))
            return 1
        if e <= k:
            print("推进为 0：k=%d %r" % (k, toks[k]))
            return 1
        stmts.append((k, e))
        k = e
    print("语句数 = %d  覆盖 token = %d/%d" % (len(stmts), k, len(toks)))
    import collections
    c = collections.Counter(toks[s] for s, e in stmts)
    print("首 token 分布:", c.most_common(18))
    if len(sys.argv) > 2:
        with open(sys.argv[2], "w", encoding="utf-8", newline="\n") as f:
            for s, e in stmts:
                f.write("%d\t%d\t%s\n" % (s, e, " ".join(toks[s:e])))
        print("已落盘 ->", sys.argv[2])
    return 0


if __name__ == "__main__":
    sys.exit(main())
