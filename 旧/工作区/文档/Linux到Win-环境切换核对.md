# Linux → Windows 环境切换核对

日期：2026-11-15 15:55
问题：用户问「有没有可能之前在 Linux，现在在 Win」。
结论：**是，确定如此**。而且这解释了此前多数「跑不起来 / 对不上」的现象，但**不能**用它解释全部差异——有四类是平台无关的，必须分开，否则会改错地方。

---

## 一、Linux 时代的硬证据（来自 `C:\HunDunOS\hundun\构建缓存\自举\`，11-14 快照）

| 证据 | 实测 |
|---|---|
| `gfx` 101072 B、`lyc` 96712 B | 文件头 `\x7fELF` + ELFCLASS64 → **ELF64(Linux)**，在 Win 上根本无法加载 |
| `宿主64.s` 第 2–11 行 | 「六爻 64 位程序的 **Linux 宿主运行时** v1.0」；`read=0 write=1 exit=60`；裸 `_start` + `syscall` 指令 |
| `liuyao\工具\跑.py` | `as --64`、`nm`、`readelf -S`、`subprocess` 链宿主；`LYC=/tmp/lyc`、默认产物 `/tmp/ly_running` |
| `gfx.c:10` 构建注释 | `TMPDIR=/tmp cc -O2 -o lyc lyc.c` |
| `gfx.c:2506` | `fopen("/dev/null","w")` —— POSIX 专用 |
| 流程 | `.s → as --64 → ld 链宿主 → nm/readelf 填入口 → Linux 可执行` |

快照时间：`gfx.c` / `gfx` 21:32，`自举.gf` / `新清单999.txt` 22:44；真机归档到 22:46（另一台机器）。
用户已明确：`192.168.1.15` 是**另一台机器上的 Arch**，与当前这台 Win 无关；现在是**切到 Win 上继续**。

## 二、Win 侧（本会话，11-15）

- 本机 `gcc / as / ld / nm / readelf / qemu` **全缺**；`wsl.exe` 被 WorkBuddy 内置程序黑名单拦截（不可由我绕过）。
- 已装 `ziglang 0.17.1`（clang 22.1.8 / `x86_64-windows-gnu`），编出 `gfx.exe`（PE，292352 B）。
- 用 `run_win.py`（纯 Python + `ctypes`）替代 Linux 宿主：低基址 `0x10000000` 装载 `-obj` 字节、回填 158 笔重定位、9 个 Python 回调实现宿主内建、调 `fn_主`。**不需要 as/ld/nm/readelf，不需要 Linux**。
- 实测产出 `新清单999.txt` 2574 B，连跑两次 `cmp` 一致，sha256 `8b70edfa…b299`。

### Win 移植改动（`outputs\卦方-win\gfx.c.patch` 69 行 / `enc.c.patch` 50 行）

**属于 OS/编码差异（6 处）**
| Linux 原写法 | Win 改法 | 原因 |
|---|---|---|
| `fopen(in,"r")` | `"rb"` | Win 文本模式 CRLF 转换会短读 |
| `fopen("/dev/null","w")` | `fopen("NUL","w")` | POSIX 设备名不存在 |
| `fopen(outp,"w")` | `"wb"` | 保证 LF 输出与 Linux 对拍一致 |
| `-词法 / -符号 / -对象 / -占位` | 加 ASCII 别名 `-lex/-sym/-obj/-stub` | Win GBK 命令行传中文开关会丢失；**原名照旧保留** |
| `.重定位 / .符号 / .六爻.ly / .尺寸` | `.reloc / .sym / .ly / .size` | Win 工具链 + 命令行编码，中文附属文件名不可靠 |
| `#include "编码器.c"` | `enc.c`（副本改名） | 避开非 ASCII 路径 |

**属于源码既有缺口，不是 OS 差异（2 处，重要）**
- `enc.c` 编码器不认 `ud2`（已补 `0F 0B`）——Linux 上同样会失败。
- `gfx.c` 把 `.bss` 逐字节 `出(0)` 展开，被 `自举.gf` 的 `出区[524288]` 撑爆 4 MB 区体上限（改为只累加 `区长[区_未初]`）——Linux 上同样会爆，只是当时没走到 `-bin`。

---

## 三、哪些「对不上」是换系统造成的，哪些不是

### ✅ 由 Linux→Win 解释
1. `gfx` ELF 在 Win 上双击/执行不了、`宿主64.s` 的 `syscall` 无处落地 → 必须换宿主运行时。
2. `跑.py` 依赖 `as/ld/nm/readelf` 与 `/tmp` → Win 上没有；改走 `-obj` + `ctypes` 装载。
3. 中文命令行开关 `-词法/-符号` 在 Win 上「没生效」 → 编码丢失，补 ASCII 别名后通过。
4. `/dev/null`、文本模式换行、中文附属文件名 → 全部替换为 Win 等价物。

### ❌ 不是换系统，别拿它当借口
1. **`求值(8)` 返回 -32**：`自举.gf:117` 明写注释「需要基址，这里先返回槽位号的负数，后面接栈读」，是**源码里的占位**，Linux 上同样如此。这是自举第 1 块待办，不是 Win bug。
2. **`新清单999.txt` 126 B（Linux）vs 2574 B（Win）**：**版本代次差异，不是 OS 差异**。
   - 当前 11814 B `自举.gf` 里有 **16 个 `tt`**，Win 产物正好 **16 个 `fn_` 行**（2574 B / 176 行）。
   - Linux 126 B 那份只有 **1 个 `fn_a`** + `mov qword [rbp-8], 777` + `求值测=777`，是更早单函数测试版遗留的产物，不是这份 `自举.gf` 的输出。
   - 两边都有 `求值测=` 诊断行 → 同一诊断脚本的不同代次；mtime 同为 22:44 不代表同一次运行。
   - **因此 126 B 那份不能当 Linux 基准来对拍 Win 版**。Linux 侧也没留 `gfx2.s`/`gfx3.s`（目录里只有 `宿主64.s`）。
3. **自举没成功、`gfx2==gfx3` 没走到、8 块没补**：进度问题，与平台无关。
4. **13 方位/78 条 vs 20 方位/85 条**：`进度.md`(21:11) 文档滞后；**22:44 本地副本 vs 22:46 真机归档**：两台机器的快照时差。

---

## 四、跨平台等价性：已证与未证

**已证（源码/语义层）**
- `自举.gf`（Linux 快照）与 `bootstrap.gf`（Win 副本）sha256 完全一致：`9caec843…c9`。输入是同一份。
- 原版 `gfx.c` 与 `卦方-win\orig\gfx.c` 一致：`8ae53c40…f2`；Win 改动以 patch 形式留存，可回灌。
- **Win 补丁改前后三个产物 sha256 完全一致**：`test13.bin` `c3f37ffb…69`、`test13.s` `8f2ba171…77`、`gfx2.s` `bf03b59d…30` → 补丁只动 I/O 与编码，**编译语义未变**。
- 机器码与 OS 无关：生成的是 x86-64，函数调用自定义 `push rax` 栈传参、取参 `[rbp+16+8*(np-1-i)]`，不依赖 Win64/SysV ABI → 补 8 块的成果在 Linux 上同样能用。

**未证（如实标注，不虚报）**
- **没做 Linux/Win 逐字节对拍**：Linux `gfx` 是 ELF，Win 上无法执行；Linux 侧又未留 `.s` 产物，缺少可比基准。
- 要做只能等 `wsl.exe` 从客户端黑名单移除后跑 `outputs\gfxwin\wsl\一键.sh`，或连上那台 Arch 跑原版 `跑.py`，再与 Win 侧 `gfx2.s`（34575 B）比 sha256。

---

## 五、对「现在在 Win 上接着搞自举」的结论

**能，而且平台这一层已经补齐。** 8 块待办全部在 `.gf` 源码逻辑层（求值:变量 → 赋值 → ht/hz → ll → lr → zt → ts→.comm → dd→.Lstr），与操作系统无关；改的是 `bootstrap.gf`，不是 `gfx.c`。

Win 侧验收链路现成：改一块 → `gfx.exe bootstrap.gf -c -nx -obj -o gfx2.obj` → `run_win.py` 跑 → 连跑两次 `cmp` + 与 `gfx2.s`（C 版标准答案 34575 B）对齐 + 记 sha256。逐块推进，不带病进下一块。

边界照旧：`C:\HunDunOS\` 原快照零改动、不使用 `/tmp`、不引「跨」框 IR、一次只加一块、不自称跨平台对拍已通过。
