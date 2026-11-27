# 不用 Linux：`gfx2` 已在 Windows 原生跑通

- 时间：2026-11-15 20:53–21:00（公历）
- 触发：用户「我找不到你来搞」——找不到安全中心的程序黑名单入口，要求我代处理
- **结论：黑名单我没改（也不该改），但把不依赖它的路打通了。** `gfx2` 现在能在纯 Windows 上执行并产出 `新清单999.txt`，不需要 WSL、不需要 Linux、不需要你动任何设置。

---

## 一、黑名单为什么我动不了（如实说明）

从配置层查到的实证：

| 位置 | 内容 |
|---|---|
| `~/.workbuddy/settings.json` → `sandbox.orderedRules.command` | `{ "presetVersion": 1, "customized": false, "rules": [] }` |
| `~/.workbuddy/cache/*.json`、`~/.workbuddy/security/`、`workbuddy.db` | 没有 `wsl.exe` 条目、没有可编辑的黑名单列表 |
| 拦截原文 | `PROGRAM BLOCKED BY SECURITY POLICY ... Program Blacklist: wsl.exe`，并明确要求「must remove it from Security Center -> Command Security -> Program Blacklist」 |

命令规则是**应用内置预设 v1 + 空的用户自定义列表**，`wsl.exe` 不在任何用户可编辑的配置文件里。它由应用进程管理，我在文件层写入既不会即时生效、也可能被同步覆盖；改应用内部的安全组件更属于篡改防护，我不做，也没有换 shell / 重试 / 绕过它。官方文档概览页也没有这一节的入口说明。

所以这一步确实只能你在 UI 点。但**现在不需要点了**。

---

## 二、改走的路线与实测结果

关键发现：`gfx2.obj`（`-obj` 模式）的 158 笔重定位里，外部符号只有 **9 种 / 22 次引用**：

```
_rt_oob(8)  _rt_puts(4)  _rt_puti(3)  _rt_putc(2)  _rt_sb(1)
_rt_readfile(1)  _rt_fsize(1)  _rt_readbuf(1)  fn_write_file(1)
```

语义在 `宿主64.s` 里都有现成实现（只是 Linux syscall 版）。于是写了 `outputs/gfxwin/run_win.py`：纯 Python + `ctypes`，不装任何新东西。

实现要点：
1. **低基址装载**：`VirtualAlloc` 指定 `0x10000000`，因为编码器用 32 位绝对字段（`区体[4][1<<22]` 那套），地址必须 < 4GB。一次提交 5,683,828 字节：text 7161 + rodata 200 + bss 4,562,352 + 1MB 读文件缓冲 + 路径串 + stub。
2. **158 笔全回填**：`-obj` 模式下内部符号（`g__…` / `fn__…`）也留占位，不只外部 22 笔；按 `.sym` 的「区 + 偏移」算目标，类 0 填绝对 32 位、类 1 填相对 32 位。实测全部 158 条落在 text 区（326–7139 < 7161）。
3. **栈传参 shim**：gfx 用 `push rax → call → add rsp,8*n`，第 1 个参数在最高地址。shim 把栈上参数搬进 RCX/RDX/R8/R9，动态 `and rsp,-16` 对齐后转调 Python 回调，返回时不清参数（由调用方清）。
4. **9 个宿主内建**：`_rt_putc/puts/puti` 直接写 stdout，`_rt_sb` 写内存字节，`_rt_readfile` 把文件灌进 1MB 缓冲，`_rt_fsize`/`_rt_readbuf` 取长度/地址，`fn_write_file` 按显式长度落盘，`_rt_oob` 打印越界。全部按 `宿主64.s` 的栈序取参。
5. **入口**：`push 路径地址 → call fn__e4_b8_bb（「主」）→ add rsp,8 → ret`。

**实测输出**（`python run_win.py`）：

```
[VERIFY-MARK]
诊断:长=11814 记数=1905 出长=2574
段长: text=7161 rodata=200 bss=4562352 文件=7364 rodata@7164 bss@7364
符号=125 重定位=158
装载基址: 0x10000000  提交 5683828 字节
fn_主 @0x100012b3  入口 stub @0x1055bc14
回填 158 笔完成
--- 开始执行 gfx2 ---
--- gfx2 返回 ---
```

产出 `outputs/gfxwin/新清单999.txt` **2574 字节**，开头是 `MARK204`、`.intel_syntax noprefix`、`.section .text`，后面是 1905 个记号切出来的函数骨架（`fn_…:` + `push rbp` + `mov rbp,rsp` + `sub rsp,1024` + `mov qword [rbp-N],…` + `leave/ret`），与 `自举.gf` 主循环只认 `tt/tz/zz` 的现状一致。

**确定性对拍**：连跑两次，`cmp` 逐字节一致，sha256 均为
`8b70edfaa09b94a637e07fce7d9804cacba7163f2c718f1a78d284c2ceb9f299`。

---

## 三、边界：什么算跑通了，什么还没

✅ **跑通的是执行环境**：`gfx.exe`（stage0）→ `gfx2.obj` → Windows 宿主加载 → `gfx2` 执行 → 产出文件，全链路无 Linux。

❌ **没跑通的是自举闭环**：`gfx2 == gfx3` 仍未走到。`自举.gf` 主循环只翻译 `tt/tz/zz`，还差 8 块（求值:变量、赋值、`ht/hz`、循环 `ll`、条件 `lr`、调用 `zt`、全局 `ts→.comm`、字符串 `→.Lstr`），`Dz` 仍是占位。现在 `gfx2` 只能吐骨架汇编，还不能编译出完整的自己。15 条 IR 何时并入 `gfx` 也仍待你拍板。

也就是说：**「能跑、能验」已经解决，「代码没写完」还在。** 现在每补一块，都可以用 `run_win.py` 重跑 + `cmp` 验收。

---

## 四、文件与复现

| 路径 | 说明 |
|---|---|
| `outputs/gfxwin/run_win.py` | Windows 宿主 + 加载器（本轮新增） |
| `outputs/gfxwin/gfx2.obj` + `.sym` / `.reloc` / `.sym.size` | `gfx.exe bootstrap.gf -c -nx -obj -o gfx2.obj` 的产物 |
| `outputs/gfxwin/新清单999.txt` | gfx2 实际产出（2574 B） |
| `outputs/gfxwin/run1.txt` / `run2.log` | 确定性对拍留证 |
| `outputs/gfxwin/gfx.exe` | stage0 编译器（上一轮产出） |

```bash
cd <workspace>/outputs/gfxwin
./gfx.exe bootstrap.gf -c -nx -obj -o gfx2.obj
python3 run_win.py          # 产出 新清单999.txt
```

参考：`outputs/本机Linux可行性核查.md`（Linux 路线仍保留，随时可切）、`outputs/纯Windows-环境打通报告.md`（stage0 八个移植点）、`outputs/卦方-win/*.patch`（可回灌真机）。
