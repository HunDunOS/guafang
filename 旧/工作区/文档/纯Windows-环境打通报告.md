# 纯 Windows 卦方工作台 · 环境打通报告

- 时间：2026-11-15 20:30–20:46（公历）
- 触发：用户「装」→ 同意 `pip install ziglang` 方案
- 结论：**工具链与 stage0 编译器已在 Windows 原生打通，四个入口全部实测通过；自举闭环仍未完成**（宿主运行时、加载器、8 块逻辑都还没做）
- 边界：`C:/HunDunOS/` 下原始快照**零改动**；所有改动只发生在工作区副本 `outputs/gfxwin/`

---

## 一、装了什么／编出什么

| 项 | 结果 |
|---|---|
| `python3 -m pip install ziglang` | ziglang **0.17.1**（101.9 MB wheel），装在 WorkBuddy 自带 Python 的 site-packages，免管理员 |
| 实际编译器 | `zig cc` = **clang 22.1.8**，目标 `x86_64-unknown-windows-gnu` |
| 编译命令 | `zig cc -O2 -std=c11 -o gfx.exe gfx.c`（`gfx.c` 只用 5 个标准 C 头，无平台依赖） |
| 产物 | `outputs/gfxwin/gfx.exe`，292352 字节，Windows 原生 PE |
| 中文标识符 | clang 直接吃 UTF-8 源文件，无需转码 |

**踩坑 1（已解）**：`python -m ziglang cc` 报 `sub-compilation of libzigc failed / unable to load ldexp.zig: AccessDenied`。原因是 zig 想把缓存写到 `E:/ai/WorkBuddy/.../vendor/` 下。把 `ZIG_GLOBAL_CACHE_DIR` / `ZIG_LOCAL_CACHE_DIR` 指向工作区可写目录后，编译一次通过。以后构建必须带这两个环境变量。

**踩坑 2（已解）**：Windows 控制台代码页 **936 (GBK)**，命令行传中文开关 `-词法` / `-符号` 到 CRT 的 `argv` 后与源码里的 UTF-8 常量对不上，开关被静默忽略（只打了正常的编译统计）。补了 ASCII 别名 `-lex` / `-sym` / `-obj` / `-stub`，中文原名保留、Linux 侧照旧可用。

---

## 二、Win 副本相对原快照的全部改动（8 类，可回灌）

patch：`outputs/卦方-win/gfx.c.patch`（69 行）、`outputs/卦方-win/enc.c.patch`（50 行）
原始对照：`outputs/卦方-win/orig/`（从 `构建缓存/自举/` 原样复制，未动）

| # | 位置 | 原 | 改 | 原因 |
|---|---|---|---|---|
| 1 | `gfx.c:242` | `#include "编码器.c"` | `#include "enc.c"` | 避免中文头文件名在 GBK 下打不开 |
| 2 | `gfx.c:2482` | `fopen(in,"r")` | `fopen(in,"rb")` | 文本模式会转换 CRLF 导致 `fread != sz` 误报「读源文件失败」 |
| 3 | `gfx.c:2506` | `fopen("/dev/null","w")` | `fopen("NUL","w")` | Windows 等价空设备 |
| 4 | `gfx.c:2507` | `fopen(outp,"w")` | `fopen(outp,"wb")` | 输出保持 LF，与 Linux 输出逐字节一致，便于 `cmp` 对拍 |
| 5 | `gfx.c:2466-2469` | 4 个中文开关 | 追加 ASCII 别名 | 见踩坑 2 |
| 6 | `gfx.c:2527` / `enc.c:655,686` | `.重定位/.符号/.六爻.ly/.尺寸` | `.reloc/.sym/.ly/.size` | 附属文件改 ASCII 名，避免 GBK 乱码文件名挡住后续小链接器 |
| 7 | `enc.c:351` | 不认 `ud2` | 补 `0F 0B` | **源码既有缺口**，栈保护/越界停机用；原来失败时报「有 0 条指令编不了」，等于没有诊断 |
| 8 | `gfx.c:2118` | `.bss` 逐字节 `出(0)` | 只累加 `区长[区_未初]` | **源码既有缺口**，见下 |

另加两条失败诊断（正常路径零输出）：编码器不认指令时打印原文、首轮编码失败时打印指令序号与文本。原来那句「有 0 条指令编不了」无法定位问题，已补上信息。

### 第 8 项的具体成因

`enc.c` 的区体是 `static unsigned char 区体[4][1<<22]`，每区上限 4 MiB，`出()` 越过就置 `总错=1`。`自举.gf` 的全局数组按 8 字节元素算：

```
位表[20000]    160000
长表[20000]    160000
出区[524288]  4194304   ← 单个就顶满 4 MiB
名位/名长/槽位  48000
合计          4562304   超出 368000 字节
```

`.bss` 本质是「只记长度、不占文件」，原实现却把全零也逐字节写进区体，既浪费又撑爆上限。改成只累加长度后，语义不变（`.bss` 本来就不 `fwrite` 落盘），回归验证输出逐字节一致（见下）。

---

## 三、实测验证（全部真实跑过）

| 用例 | 命令 | 结果 |
|---|---|---|
| 文本模式 | `gfx.exe test13.gf -o test13.s` | ✅ 10794 B，26 字符串 / 4 全局 / 16 函数 |
| 词法流 | `gfx.exe test13.gf -lex` | ✅ 1074 行 / 10183 B，中文记号正常 |
| 符号表 | `gfx.exe test13.gf -sym` | ✅ 21 行 / 375 B |
| 字节模式 | `gfx.exe test13.gf -bin -o test13.bin` | ✅ `.text 2203 / .rodata 428 / .bss 262176 / 回填 131（外部 55）✓`，产物 2632 B |
| 对象模式 | `gfx.exe test13.gf -obj -o test13.obj` | ✅ 产出 `.obj` + `.sym` + `.sym.size` + `.reloc` + `.ly`，符号表 80 个 |
| 自举文本 | `gfx.exe bootstrap.gf -c -o gfx2.s` | ✅ 34575 B，21 字符串 / 12 全局 / 16 函数 `[模块]` |
| 自举词法 | `gfx.exe bootstrap.gf -lex` | ✅ 2945 行 / 25842 B |
| **自举字节** | `gfx.exe bootstrap.gf -c -nx -bin -o gfx2.bin` | ✅ `.text 7161 / .rodata 200 / .bss 4562352 / 回填 245（外部 22）✓`，产物 **7364 B** |

**回归对拍**（改动前后 sha256 逐字节一致，证明修 `.bss` 与补 `ud2` 没有改变既有输出）：

```
test13.bin  c3f37ffb0d5ffcc5412b1739b07542c6ad2c73c2a3e2deea2e3eb2dab8131c69  改前=改后
test13.s    8f2ba1717ec84e2ed7b16a9be0b5b37e8cbc0a4153b77adde4e17e7673a6f3d7  改前=改后
gfx2.s      bf03b59da2e8b2e50a1323863e933a2cda57e68b1bf202ee2f0f4b6b078beb30  改前=改后
```

---

## 四、一个改变可行性判断的发现

之前担心「Linux 生成的机器码按 SysV ABI 传参，Windows x64 用 RCX/RDX/R8/R9，直接跑会错」。查源码后**这个担心不成立**：

- `gfx.c:750-764`：所有函数调用都是 `expr → push rax`，然后 `call fn_名字`，返回后 `add rsp, 8*n` —— **全部栈传参**
- `gfx.c:2039-2041`：被调函数里参数偏移固定为 `[rbp+16+8*(np-1-i)]`
- `gfx.c:2055`：`push rbp; mov rbp, rsp; sub rsp, framesz`

也就是说 gfx 自带一套与操作系统 ABI 无关的调用约定。Windows 宿主函数只要按同样的栈约定取参即可，**不需要 RCX/RDI 转换层**。这是「纯 Windows 换宿主运行时即可闭环」判断的硬证据。

---

## 五、还剩什么（明确未做，不虚报）

1. **Windows 宿主运行时**：`-bin` 出的 `gfx2.bin` 有 **22 个外部符号**未回填。`自举.gf` 用到的内建是：`载文件 / 文件长 / 取缓冲 / 写字 / fh / 写串 / 写数 / 写字节 / 写文件`。现有 `宿主64.s` 是 Linux syscall 裸 `_start`，不能直接用。
2. **加载/链接器**：需要把 `.text + .rodata` 贴进可执行内存、按 `.sym` / `.reloc` 回填 22 个外部符号、分配 4.5 MB `.bss`，再调到 `fn_主`。`跑.py` 依赖 `/tmp` + `as/ld/nm/readelf`，不能用。
3. **自举 8 块**：求值:变量、赋值、`ht/hz`、循环 `ll`、条件 `lr`、调用 `zt`、全局 `ts→.comm`、字符串 `→.Lstr`；`Dz` 仍是占位。**一块都还没补**。
4. `gfx2 == gfx3` 闭环：**没走到，没通过**。
5. 15 条 IR 何时并入 `gfx`：仍待你拍板。
6. 真机 `AI/卦方` 归档：仍是待传包状态（`outputs/卦方归档/`），真机 22/tcp 依旧不通，本地 22:44 快照不可直接盖 22:46 版。
7. `进度.md` / 指令集标题口径（13 方位 vs 20 方位 / 85 条）：仍待统一。

---

## 六、下一步（按「一次只加一块逐块验证」）

**推荐先做第 1+2 块**：写 `宿主-win`（C + 少量栈传参 shim）和 `加载-win.py`（ctypes `VirtualAlloc` + 按 `.sym/.reloc` 回填），验收标准定为：用 `gfx2.bin` 跑 `自举.gf`，能产出 `新清单999.txt` 且内容含 `MARK204`。这一步不碰自举 8 块逻辑，只把「能执行」打通。

跑通后再逐块补 8 块，每块用 `gfx2.s` vs `gfx3.s` 的 `cmp` 验收。

---

## 七、文件清单

| 路径 | 说明 |
|---|---|
| `outputs/gfxwin/gfx.exe` | Windows 原生 stage0 编译器 |
| `outputs/gfxwin/gfx.c` / `enc.c` | 唯一有效的 Win 构建源（含 8 类改动） |
| `outputs/gfxwin/test13.gf` / `bootstrap.gf` / `bootstrap5.gf` / `lex.gf` | ASCII 化测试输入（避免中文路径） |
| `outputs/gfxwin/gfx2.s` / `gfx2.bin` | 自举源码的汇编与机器码产物 |
| `outputs/gfxwin/zig-global/` / `zig-local/` | zig 缓存（构建时必须指向这里） |
| `outputs/卦方-win/orig/` | 原快照对照（未改动） |
| `outputs/卦方-win/gfx.c.patch` / `enc.c.patch` | 可回灌到真机的差异 |
| `outputs/卦方-win/源码/` | 原快照直拷，仅作对照 |
| `outputs/纯Windows-卦方落地方案.md` | 上一轮的方案（本轮已落地一半） |

**构建复现**（两个缓存变量不能省）：

```bash
Z="C:/Users/user/.workbuddy/binaries/python/versions/3.13.12/Lib/site-packages/ziglang/zig.exe"
D="C:/Users/user/WorkBuddy/2026-11-15-19-37-02/outputs/gfxwin"
export ZIG_GLOBAL_CACHE_DIR="$D/zig-global" ZIG_LOCAL_CACHE_DIR="$D/zig-local"
"$Z" cc -O2 -std=c11 -o "$D/gfx.exe" "$D/gfx.c"
```
