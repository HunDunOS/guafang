# -*- coding: utf-8 -*-
"""把卦方源码里的中文标识符全部改成 ASCII 缩写。
规矩：00 注释里不动（注释允许中文）；03 字符串里只换内建名（自举里靠字符串比较内建名）。
"""
import re, os, sys

# 内建名（gfx.c 内建表 + 源码调用 + 自举里的字符串比较）
BUILTIN = {
    "写字节": "putc", "写数": "puti", "写串": "puts", "写字": "putw",
    "读文件": "slurp", "写文件": "wrfile", "文件长": "fsize", "载文件": "rdfile",
    "取缓冲": "rdbuf", "读缓冲": "rdbuf", "读文件长": "fsize", "载入": "rdfile",
    "屏宽": "scw", "屏高": "sch", "帧址": "fbad", "行宽": "pitch", "内存": "mem",
    "毫秒": "ms", "键": "key", "鼠x": "msx", "鼠y": "msy", "鼠钮": "msb",
    "轮询": "poll", "时": "hr", "分": "mi", "秒": "se", "睡": "sleep",
    "绘点": "px", "取点": "getpx", "绘块": "fill", "绘框": "frame",
    "绘字": "text", "绘数": "dnum", "绘十六": "dhex", "绘块混": "fillb",
    "滚屏": "sup", "滚块": "srect",
    "端入": "in8", "端入字": "in16", "端出": "out8", "端出字": "out16",
    "读32": "ld32", "写32": "st32", "读8": "ld8", "写8": "st8",
    "停机": "halt", "调用": "icall", "读CPUID": "cpuid",
    "CPUE": "ca", "CPUB": "cb", "CPUC": "cc", "CPUD": "cd",
    "端出32": "out32", "端入32": "in32",
}

# 用户标识符（变量 / 函数 / 参数）
USER = {
    # ---- bootstrap.gf 全局状态 ----
    "缓冲": "buf", "长": "len", "记数": "cnt", "出长": "olen", "槽": "slot",
    "名数": "nname", "找索引": "idx", "else号": "elno", "括号深": "pdepth",
    "else栈顶": "estop", "位表": "bittab", "长表": "lentab", "出区": "outbuf",
    "名位": "nmpos", "名长": "nmlen", "槽位": "slotpos", "参标": "argmark",
    "else栈": "elstack", "深栈": "dstack", "型栈": "tstack", "顶栈": "topstack",
    "串数": "nstr", "串位": "strpos", "串长": "slen", "全位表": "gpos",
    "全大表": "gsize", "全初": "ginit", "全局数": "nglob",
    # ---- bootstrap.gf 函数 ----
    "曼": "mgl", "同": "same", "查全": "findall", "登全局": "regglob",
    "登串": "regstr", "串转数": "str2num", "数长度": "numlen", "无load": "noload",
    "数字左": "numleft", "打十六": "hexout", "同tok": "sametok",
    "全索引": "allidx", "二op": "twoop", "跳过": "skip", "位": "bitn",
    # ---- bootstrap.gf 局部 ----
    "载荷": "pl", "果": "r", "跳过2": "skip2", "内建名": "bname", "比较": "cmp",
    "值": "v", "全命中": "allhit", "和": "sum", "自增已": "incdone", "有": "has",
    "已": "done", "址": "addr", "末": "endp", "参位": "apos", "是名": "isname",
    "右括": "rp", "计数器": "counter", "真": "tv", "假": "fv", "串": "s", "表": "tab",
    "zz已": "zzdone", "参已": "argdone", "有函": "hasfn", "字节": "byte", "起": "start",
    "符": "ch", "加一": "plus1", "移": "shv", "零": "zero", "中": "mid",
    # ---- 学/ 教程与 测试/ ----
    "数": "num", "甲": "A", "乙": "B", "丙": "C", "主": "zhu",
    "边长": "side", "半径": "rad", "数表": "numtab", "乙址": "yaddr",
    "参数": "argv", "相加": "addv", "平方": "sq", "阶乘": "fact", "格子": "cell",
    "平方面积": "sqarea", "系数": "coef", "圆面积": "carea", "圆周率近似": "PIv",
    "结果": "res", "等于": "iseq", "一真一假": "oneT", "开头": "head", "结束": "tail",
    "交换": "swap", "读文件": "slurp",
    # ---- 比较/逻辑里出现的 ----
    "到": "to", "与": "andv", "或": "orv",
}

# 只在注释里出现、不该被换的（含标识符子串的词）保护：按长度降序替换
ALL = {}
ALL.update(BUILTIN)
ALL.update(USER)
KEYS = sorted(ALL, key=len, reverse=True)

IDCH = r'A-Za-z0-9_\u4e00-\u9fff'
PAT = {k: re.compile(r'(?<![' + IDCH + r'])' + re.escape(k) + r'(?![' + IDCH + r'])') for k in KEYS}
STRPAT = {k: re.compile(r'(?<![' + IDCH + r'])' + re.escape(k) + r'(?![' + IDCH + r'])')
          for k in BUILTIN}


def split_code(line):
    """把一行拆成 [(是否代码, 文本)]，00 注释与非 00 部分分开。"""
    i = line.find('00')
    while i != -1:
        # 00 只有在前面不是标识符字符时才算注释（与 gfx 词法器一致）
        if i == 0 or not re.match('[' + IDCH + ']', line[i - 1]):
            return [(True, line[:i]), (False, line[i:])]
        i = line.find('00', i + 1)
    return [(True, line)]


def repl_str(seg):
    """在 03...03 字符串内部：只替换内建名。"""
    out, i = [], 0
    while True:
        j = seg.find('03', i)
        if j == -1:
            out.append(seg[i:])
            return out and ''.join(out) or seg
        k = seg.find('03', j + 2)
        if k == -1:
            out.append(seg[i:])
            return ''.join(out)
        out.append(seg[i:j + 2])
        body = seg[j + 2:k]
        for name in sorted(BUILTIN, key=len, reverse=True):
            body = STRPAT[name].sub(BUILTIN[name], body)
        out.append(body + '03')
        i = k + 2


def repl_code(seg):
    for k in KEYS:
        seg = PAT[k].sub(ALL[k], seg)
    return repl_str(seg)


def conv(path):
    src = open(path, encoding='utf-8').read()
    outl = []
    for ln in src.splitlines(True):
        parts = split_code(ln.rstrip('\n'))
        new = []
        for iscode, txt in parts:
            new.append(repl_code(txt) if iscode else txt)
        tail = '\n' if ln.endswith('\n') else ''
        outl.append(''.join(new) + tail)
    dst = ''.join(outl)
    if dst != src:
        open(path, 'w', encoding='utf-8', newline='\n').write(dst)
        return True
    return False


if __name__ == '__main__':
    root = sys.argv[1]
    files = [os.path.join(root, 'bootstrap.gf')]
    for d, _, fs in os.walk(root):
        for f in fs:
            if f.endswith('.gf') and os.path.join(d, f) not in files:
                files.append(os.path.join(d, f))
    n = 0
    for p in files:
        if conv(p):
            n += 1
            print('改了', p)
    print('--- 共改动', n, '个文件')
