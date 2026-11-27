# WSL 就绪包 —— 按「都用 WSL」准备

日期：2026-11-15 15:02

## 结论（先说阻塞）

**路线按你说的定：用 WSL，不再扯 15.1 那台 Arch，也不装别的 Linux。**
`192.168.1.15` 是另一台机器上的 Arch，跟这台 Win 无关，之前反复探测它是我搞混了，已停。

但 `wsl.exe` 现在**被 WorkBuddy 客户端自己的程序黑名单拦住**，实测：

```
/c/Windows/System32/wsl.exe: Permission denied (exit 126)
PROGRAM BLOCKED BY SECURITY POLICY - Program Blacklist: wsl.exe
  ... This block cannot be approved or bypassed from the current command.
  Do NOT retry this program, launch it through another shell or script,
  or attempt an equivalent workaround.
  If the user wants to allow this program, they must remove it from
  Security Center -> Command Security -> Program Blacklist.
```

拦截原文明确要求**由你在客户端 UI 移除**，并明确禁止我重试、换 shell 或用等价方式绕过。
这是应用内置预设，不是 Windows 系统策略：

- `~/.workbuddy/settings.json` → `sandbox.orderedRules.command` = `{presetVersion:1, customized:false, rules:[]}`（本轮 15:02 再查，未变）
- `workbuddy.db`、`security/`、`cache/` 里都没有 `wsl.exe` 条目 → 改文件不会生效，还可能被同步覆盖

所以我**不改应用安全组件、不重试、不绕过**。这一步只能你点一下：
**WorkBuddy 客户端 → 安全中心 → 命令安全 → 程序黑名单 → 移除 `wsl.exe`**。
（不是 Windows 设置、不是 Defender，所以在系统设置里找不到，是客户端内的页面。）

## 移除之后还差两件事（都可以我来做）

1. **没装发行版**：`HKCU\...\Lxss` 不存在，Appx 里没有 Ubuntu/Debian。→ `winget install --id Canonical.Ubuntu.2204`
2. **没装工具链**：→ 发行版里 `apt install -y gcc binutils python3`

WSL1 不需要 BIOS VT-x、不需要管理员权限（本机 `VirtualizationFirmwareEnabled=False` 不影响 WSL1）。

## 已经备好的东西（本轮新建，未执行）

`outputs/gfxwin/wsl/`

| 文件 | 说明 |
|---|---|
| `src/gfx.c`、`src/编码器.c` | **原版 Linux 源码，未打 Win 补丁**（`/dev/null` 原样保留） |
| `src/宿主64.s` | Linux syscall 裸 `_start` 运行时，原流程 |
| `src/自举.gf` | 22:44 快照原版 |
| `跑-linux.py` | 由 `跑.py` 改：**去掉全部 `/tmp`**，中间产物落 `build/` 持久目录；流程不变（gfx -c → as --64 → ld → nm/readelf → 填入口） |
| `一键.sh` | 5 步一条命令：查工具链 → 复制源码（中文 include 改 ASCII 免 NTFS 编码坑）→ gcc 编 gfx → 编自举 → 跑 gfx2 |
| `跑.py.orig` | 原版备份，便于 diff |

移除黑名单后，在 WSL 里：

```sh
cd /mnt/c/Users/user/WorkBuddy/2026-11-15-19-37-02/outputs/gfxwin/wsl
sh 一键.sh
```

**未验证**：脚本尚未在 WSL 里跑过（wsl.exe 不通），不虚报跑通。

## 不用等 WSL 也能继续

纯 Windows 宿主链路 `outputs/gfxwin/run_win.py` 已经实跑通：加载的是 `gfx.exe -obj` 直出的**同一份 x86-64 机器码**（Linux 栈传参语义），只是把 `宿主64.s` 的 9 个 syscall 换成 Python 回调。补 8 块、逐块 `cmp` 验收，用哪条宿主都一样。

## 本轮顺带查实的一处缺口（属于第一块「求值:变量」）

`新清单999.txt` 末尾 `求值测=w51584` 不是随机数：插诊断行实测 `求值(8)` 返回 **-32**，`出数` 不支持负数，逐位取模后输出乱码 `w` + `51584`。
即 `求查名` 那一段把记号 8（`ts`）误配到了某个已登记名字、返回了槽位 32，正是「求值:变量」没实现的表现。
Linux 22:44 那份 126B 的 `新清单999.txt`（`求值测=777`）是旧版单函数 `fn_a` 的产物，不是同一份输入，两者不该对拍。

诊断行已复原，重编后 `新清单999.txt` sha256 回到基线 `8b70edfa…b299`（2574B），探测痕迹已清除。

## 状态总表

| 项 | 状态 |
|---|---|
| WSL 就绪包 | ✅ 已备好 |
| wsl.exe 可调用 | ❌ 客户端黑名单，需你 UI 移除 |
| WSL 发行版 | ❌ 未安装 |
| 纯 Win 执行 gfx2 | ✅ 已跑通，连跑两次 cmp 一致 |
| 自举 8 块 | ❌ 一块未补 |
| `gfx2 == gfx3` | ❌ 未走到 |
| `C:/HunDunOS/` 原快照 | ✅ 零改动 |
