# 纯 Windows 继续卦方：可行性更正与落地方案

> 2026-11-15 20:25。起因：用户判断「工具链缺，有没有可能只是没安装」。
> **本轮全部为只读核查，未安装任何东西、未改动 `C:/HunDunOS/` 下任何文件。**

## 一、更正：你判断对了，就是没装

我上一轮说「纯 Windows 结构性做不了 `gfx2==gfx3` 闭环」，**说满了**，这里更正：

- 不能直接在 Windows 跑的是**现成的 `宿主64.s`**：Linux syscall 裸 `_start`（`read=0 / write=1 / exit=60` + `syscall` 指令），7 处 syscall，靠 `ld` 链成 Linux ELF。
- 但**自举闭环本身不绑定 Linux**。它只要求「能执行 gfx2 生成的机器码并比较输出」，运行时是可以换的。
- 所以准确说法：**缺的是工具链和 Windows 宿主运行时，不是 Windows 不行。**

本轮实证：

| 项 | 结果 |
|---|---|
| winget | `v1.11.510`，可用 |
| pip | `26.1.2`（Python 3.13.14 64bit），可用 |
| `ctypes` + `kernel32.VirtualAlloc` | 可用（标准库，能分配可执行内存） |
| PATH / Program Files / `AppData\Local\Programs` / Downloads / Desktop | **均无** gcc / clang / cl / as / ld / lld，也无现成工具链安装包 |
| WSL | 唯一「装了但用不了」的：被安全策略禁止启动 |

→ **确实是没安装**，而且安装能力是现成的。

## 二、两条已查证存在的安装路径

| | 命令 | 特点 |
|---|---|---|
| **A（推荐）** | `python3 -m pip install ziglang` | `pip index versions ziglang` 查到 **0.17.1** 可用；Zig 自带 `cc` + `as` + `ld`/`lld` + `nm`/`objdump`，纯用户目录、无需管理员、不写系统 |
| B | `winget install --id MartinStorsjo.LLVM-MinGW.UCRT` | winget 搜索确认 `23.1.4-20261020` 存在；系统级安装，可能要授权 |
| B′ | `winget install --id CodeBlocks.CodeBlocks.MinGW` | `25.03`，带 IDE，更重 |

装完先验证入口（例如 `python3 -m ziglang version`），再往下走；不要凭猜写命令。

## 三、一个让 Windows 路线更短的既有能力

`gfx.c` 本来就留有这些开关（第 2460–2471 行）：

```
-bin    经 编码器.c 不经 as / 不经 ld，直出 x86-64 机器码
-词法   只吐词法流，专门给 stage1 对拍
-符号   只吐符号表，给 stage1 的 M2 对拍
-对象   可重定位对象（-bin + 占位）
```

`编码器.c` 头部写明「六爻 → x86-64 机器码 v1.0（不经 as，不经 ld）」，还做了跳转松弛以和 `as` 输出逐字节对齐。
所以纯 Windows **不必复刻 Linux 的 `as/ld/nm/readelf` 全套**；极简路线甚至可以用 `ctypes + VirtualAlloc` 直接加载 `-bin` 输出的机器码来执行 gfx2，宿主函数用 `CFUNCTYPE` 回调回填。

## 四、落地步骤（全程不需要 Linux）

1. 装工具链（A 或 B）。
2. 编译 stage0：`gfx.c` 只用 `stdio.h / stdlib.h / string.h / stdarg.h / ctype.h`，任何 C 编译器都能出 `gfx.exe`。
3. 写 Windows 宿主运行时 `宿主64-win.c`（约百行 C）：提供 `自举.gf` 实际用到的内建 —— `载文件 / 文件长 / 取缓冲 / 写串 / 写数 / 写字节 / 写文件 / 写字(_rt_sb)`，替代 `宿主64.s` 的 syscall 与 `_start`。
4. 写 `跑-win.py`：`gfx.exe -c` 出 `.s` → 汇编 → 与 `宿主64-win.o` 链成 PE → 填 `_宿_入口`。原 `跑.py` 靠 `nm/readelf` 读 ELF 定位，Windows 版需换成 COFF 符号读取，或在链接脚本里把入口定死（对应铁律「`--defsym` 会被忽略 → 基址写死」）。
5. 逐块补 8 块，每块 `cmp` 验收。

## 五、写码前先记下的 4 个移植点（均已定位到行）

| 位置 | 问题 |
|---|---|
| `gfx.c:2506` | `bin_mode` 下 `fopen("/dev/null", "w")`，Windows 无此路径 → 改 `"NUL"` 或条件编译 |
| `跑.py:25` | 默认输出 `/tmp/ly_running`，违反「禁用 /tmp」约定 → 改持久目录 |
| `跑.py:36/40/43/51/63` | 依赖 `as/ld/nm/readelf`（Linux ELF 工具）→ Windows 版换工具或走 `-bin` |
| `宿主64.s` | `offset _kernel_stack_top`、`syscall`、`_start`、栈传参约定 → 不能直接用 |

## 六、验收口径（不许虚报）

1. 先用 `gfx.exe` 编译 `测13方位.gf`，**15 项全过**才算 stage0 移植成功。
2. 再走闭环：`gfx.exe 自举.gf → gfx2.s` → 链成 `gfx2.exe` → `gfx2.exe 自举.gf → gfx3.s` → **`cmp gfx2.s gfx3.s` 一致**才算自举成功。
3. 每补一块跑一次；在能验证之前，不做「只写不验」的批量改动。

## 七、待授权

安装工具链 = 联网下载 + 写入用户/系统目录，属于外部动作，等你一个短指令再动手。
在此之前不改 `C:/HunDunOS/` 下任何源码；归档「待传包」已在 `outputs/卦方归档/`。
