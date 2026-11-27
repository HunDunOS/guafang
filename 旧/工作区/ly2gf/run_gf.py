#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""run_gf.py —— 任意卦方 .gf 程序的 Windows 宿主执行器（不依赖 WSL / as / ld）

与 run_win.py 的区别：入口不再写死成「读 bootstrap.gf 写新清单999.txt」，
而是自动认 fn_main / fn_zhu / fn_主 三种入口，按 0 参数调用，把程序输出打到 stdout。

用法：
    python run_gf.py 程序.gf         # 编译 + 装载 + 执行
    python run_gf.py 程序.obj         # 直接用已编好的对象
"""
import ctypes
import os
import struct
import subprocess
import sys
from ctypes import wintypes

HERE = os.path.dirname(os.path.abspath(__file__))
GFX = os.path.join(HERE, "..", "lic-fix", "gfx_new.exe")

MEM_COMMIT, MEM_RESERVE = 0x1000, 0x2000
PAGE_EXECUTE_READWRITE = 0x40
SLURP_SIZE = 1 << 20
BASES = (0x10000000, 0x20000000, 0x30000000, 0x40000000, 0x50000000, 0x60000000)

_k32 = ctypes.windll.kernel32
VirtualAlloc = _k32.VirtualAlloc
VirtualAlloc.restype = ctypes.c_void_p
VirtualAlloc.argtypes = [ctypes.c_void_p, ctypes.c_size_t, wintypes.DWORD, wintypes.DWORD]

CALLBACKS = []
OUT = sys.stdout.buffer


def out(b):
    OUT.write(b)
    OUT.flush()


def cstr(addr):
    return ctypes.string_at(addr)


def align4(n):
    return (n + 3) & ~3


def mov_stack(reg, disp):
    op = ((0x48, 0x8B, 0x4C, 0x24), (0x48, 0x8B, 0x54, 0x24),
          (0x4C, 0x8B, 0x44, 0x24), (0x4C, 0x8B, 0x4C, 0x24))[reg]
    return bytes(op) + bytes([disp])


def make_shim(nargs, cb_addr):
    b = bytearray()
    for k in range(min(nargs, 4)):
        b += mov_stack(k, 8 * (nargs - k))
    b += bytes([0x53])
    b += bytes([0x48, 0x89, 0xE3])
    b += bytes([0x48, 0x83, 0xE4, 0xF0])
    b += bytes([0x48, 0x83, 0xEC, 0x20])
    b += bytes([0x48, 0xB8]) + struct.pack("<Q", cb_addr)
    b += bytes([0xFF, 0xD0])
    b += bytes([0x48, 0x89, 0xDC])
    b += bytes([0x5B])
    b += bytes([0xC3])
    return bytes(b)


def build_obj(gf_path, obj_path):
    cmd = [GFX, gf_path, "-c", "-nx", "-obj", "-o", obj_path]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0 or not os.path.exists(obj_path):
        sys.stderr.write((r.stdout or "") + (r.stderr or ""))
        return False
    return True


def main():
    if len(sys.argv) < 2:
        print("用法: python run_gf.py 程序.gf")
        return 2
    src = os.path.abspath(sys.argv[1])
    if src.endswith(".gf"):
        obj = os.path.join(HERE, "build", os.path.basename(src)[:-3] + ".obj")
        os.makedirs(os.path.dirname(obj), exist_ok=True)
        if not build_obj(src, obj):
            return 1
    else:
        obj = src

    for p in (obj, obj + ".sym", obj + ".sym.size"):
        if not os.path.exists(p):
            print("缺文件:", p)
            return 1

    text_len, rodata_len, bss_len = map(int, open(obj + ".sym.size").read().split())
    blob = bytearray(open(obj, "rb").read())
    rodata_base = align4(text_len)
    bss_base = align4(rodata_base + rodata_len)

    syms = {}
    for line in open(obj + ".sym", encoding="utf-8"):
        p = line.split()
        if len(p) >= 3:
            syms[p[0]] = (int(p[1]), int(p[2]))
    relocs = []
    if os.path.exists(obj + ".reloc"):
        for line in open(obj + ".reloc", encoding="utf-8"):
            p = line.split()
            if len(p) >= 3:
                relocs.append((int(p[0]), int(p[1]), p[2]))

    slurp_off = bss_base + bss_len
    extra_off = slurp_off + SLURP_SIZE
    total = extra_off + 64 * 1024

    base = None
    for cand in BASES:
        a = VirtualAlloc(ctypes.c_void_p(cand), total, MEM_COMMIT | MEM_RESERVE,
                         PAGE_EXECUTE_READWRITE)
        if a:
            base = a
            break
    if not base:
        print("低地址分配失败")
        return 1

    sec_base = {0: base, 1: base + rodata_base, 2: base + bss_base}
    slurp_addr = base + slurp_off

    CT = ctypes.CFUNCTYPE(ctypes.c_uint64, ctypes.c_uint64, ctypes.c_uint64,
                          ctypes.c_uint64, ctypes.c_uint64)

    def h_putc(a, _1, _2, _3):
        out(bytes([a & 255]))
        return 0

    def h_puts(a, _1, _2, _3):
        out(cstr(a))
        return 0

    def h_puti(n, _1, _2, _3):
        out(str(ctypes.c_int32(n & 0xffffffff).value).encode())
        return 0

    def h_oob(_0, _1, _2, _3):
        out(b"[OOB]")
        return 0

    def h_sb(addr, byte, _2, _3):
        ctypes.memmove(addr, bytes([byte & 255]), 1)
        return 0

    def h_fsize(path, _1, _2, _3):
        try:
            return os.path.getsize(cstr(path).decode("utf-8"))
        except OSError:
            return 0

    def h_readfile(path, _1, _2, _3):
        try:
            data = open(cstr(path).decode("utf-8"), "rb").read()
        except OSError:
            return 0
        n = min(len(data), SLURP_SIZE)
        ctypes.memmove(slurp_addr, data[:n], n)
        return n

    def h_readbuf(_0, _1, _2, _3):
        return slurp_addr

    def h_getc(_0, _1, _2, _3):
        return 0

    def h_slurp(path, len_addr, _2, _3):
        try:
            data = open(cstr(path).decode("utf-8"), "rb").read()
        except OSError:
            data = b""
        n = min(len(data), SLURP_SIZE)
        ctypes.memmove(slurp_addr, data[:n], n)
        if len_addr:
            ctypes.memmove(len_addr, struct.pack("<Q", n), 8)
        return slurp_addr

    def h_write_file(path, content, length, _3):
        try:
            with open(cstr(path).decode("utf-8"), "wb") as f:
                f.write(ctypes.string_at(content, int(length)) if int(length) > 0 else cstr(content))
            return 1
        except OSError:
            return 0

    spec = [
        ("_rt_putc", 1, h_putc), ("_rt_puts", 1, h_puts), ("_rt_puti", 1, h_puti),
        ("_rt_oob", 0, h_oob), ("_rt_sb", 2, h_sb), ("_rt_fsize", 1, h_fsize),
        ("_rt_readfile", 1, h_readfile), ("_rt_readbuf", 0, h_readbuf),
        ("_rt_getc", 0, h_getc), ("_rt_slurp", 2, h_slurp),
        ("fn_write_file", 3, h_write_file),
    ]
    cb_addr = {}
    for name, n, fn in spec:
        cb = CT(fn)
        CALLBACKS.append(cb)
        cb_addr[name] = ctypes.cast(cb, ctypes.c_void_p).value

    cursor = extra_off
    shim_addr = {}
    for name, n, fn in spec:
        s = make_shim(n, cb_addr[name])
        ctypes.memmove(base + cursor, s, len(s))
        shim_addr[name] = base + cursor
        cursor += (len(s) + 15) & ~15

    dummy = os.path.basename(src).encode("utf-8") + b"\0"
    ctypes.memmove(base + cursor, dummy, len(dummy))
    arg_addr = base + cursor
    cursor += (len(dummy) + 15) & ~15

    entry_name = next((n for n in ("fn_main", "fn_zhu", "fn__e4_b8_bb") if n in syms), None)
    if entry_name is None:
        cands = [n for n in syms if n.startswith("fn_")]
        print("找不到入口符号，可用:", cands)
        return 1
    entry_fn = sec_base[syms[entry_name][0]] + syms[entry_name][1]

    nargs = 0
    stub = (bytes([0x68]) + struct.pack("<I", arg_addr) +
            bytes([0x48, 0xB8]) + struct.pack("<Q", entry_fn) +
            bytes([0xFF, 0xD0, 0x48, 0x83, 0xC4, 0x08, 0xC3]))
    ctypes.memmove(base + cursor, stub, len(stub))
    entry_stub = base + cursor

    def sym_addr(name):
        if name.startswith("rip+"):
            name = name[4:]
        if name in syms:
            s, o = syms[name]
            return sec_base[s] + o
        if name in shim_addr:
            return shim_addr[name]
        raise KeyError(name)

    unresolved = []
    for pos, cls, name in relocs:
        try:
            target = sym_addr(name)
        except KeyError:
            unresolved.append(name)
            continue
        field = base + pos
        if cls == 0:
            v, width = target, 4
        elif cls == 1:
            v, width = target - (field + 4), 4
        else:
            v, width = target - (field + 1), 1
        blob[pos:pos + width] = struct.pack("<I", v & 0xffffffff)[:width]
    if unresolved:
        print("未解析符号:", sorted(set(unresolved)))
        return 1

    ctypes.memmove(base, bytes(blob), len(blob))
    ctypes.CFUNCTYPE(ctypes.c_uint64)(entry_stub)()
    return 0


if __name__ == "__main__":
    sys.exit(main())
