# 本机能不能装一个 Linux · 实证核查

- 时间：2026-11-15 20:48（公历）
- 触发：用户「难道就不能安装一个Linux吗」
- **结论：能装，而且包都在 winget 里。** 之前记的「WSL 被安全策略禁止启动」要更正：不是 Windows 系统禁了 WSL，是 **WorkBuddy 沙箱的程序黑名单拦了 `wsl.exe` 这个进程**，用户从安全中心移除即可。
- 本轮全部为只读探测，未安装任何东西、未启动 WSL、未绕过任何安全策略。

---

## 一、实证结果

| 检查项 | 实测 | 含义 |
|---|---|---|
| `C:\Windows\System32\wsl.exe` | 存在，258048 B（2026-03-07） | WSL 框架**已装** |
| `C:\Windows\System32\lxss\lib` | 存在 | WSL 组件在 |
| `HKLM:\SOFTWARE\...\Lxss` | 存在 | 系统级 WSL 已注册 |
| `HKCU:\SOFTWARE\...\Lxss` | **不存在** | **一个 Linux 发行版都没装** |
| 调用 `wsl.exe` | `PROGRAM BLOCKED BY SECURITY POLICY ... Program Blacklist: wsl.exe` | 是 WorkBuddy 命令安全的**程序黑名单**，不是系统策略、不是功能未启用 |
| 当前权限 | `Administrator = False` | 启用系统功能/装驱动类操作要管理员 |
| CPU | i5-9300H，`VirtualizationFirmwareEnabled = False` | BIOS 里 VT-x 没开 → WSL2 / VirtualBox / VMware / Hyper-V / Docker 都会受影响；**WSL1 不受影响** |
| winget 可装包 | `Microsoft.WSL 3.0.5`、`Canonical.Ubuntu 2204.1.8.0`、`Canonical.Ubuntu.1804`、`Oracle.VirtualBox 7.2.22`、`QEMU 11.1.0` | 装 Linux 的软件源完全可用 |
| 真机 `192.168.1.15` | 22 / 222 / 2222 / 8022 / 80 / 445 / 5900 **全不通** | 那台 Linux 在线但管理端口没开 |

拦截信息里明确写了：`If the user wants to allow this program, they must remove it from Security Center -> Command Security -> Program Blacklist.` 这一步只能由你操作；我不会换 shell、改配置或用等效方式绕过它。

---

## 二、四条路，按省事排序

| # | 路 | 你要做 | 需要管理员 / BIOS | 能否复用原 Linux 流程 |
|---|---|---|---|---|
| 1 | **放行 WSL + 装 Ubuntu（WSL1）** | ① 安全中心 → 命令安全 → 程序黑名单，移除 `wsl.exe`；② `winget install Canonical.Ubuntu`（或 `wsl --install -d Ubuntu --version 1`） | **都不需要**（走商店/WSL1） | ✅ `gcc/as/ld/nm/readelf` 齐全，能编 `宿主64.s`、能跑 Linux ELF |
| 2 | **真机起 sshd** | 去 `192.168.1.15` 把 SSH 打开 | 真机侧 | ✅ 原流程零改动，最原汁原味 |
| 3 | **装完整 Linux 虚拟机** | `winget install Oracle.VirtualBox`，先去 BIOS 开 VT-x | **要 BIOS + 管理员**（驱动） | ✅ 但最重，要装系统、传文件 |
| 4 | **不装 Linux，继续纯 Windows** | 无 | 无 | ❌ 要写 Windows 宿主 + 加载器（上一轮报告里的下一块） |

补充：
- **WSL1 就够用**。WSL1 是系统调用翻译层，能直接运行 Linux ELF，跑 `gcc / as / ld / nm / readelf` 没问题；不需要 VT-x。只有 WSL2（真 Linux 内核 + Hyper-V）才需要 VT-x。
- QEMU for Windows 的 TCG 纯软件模拟也不需要 VT-x，但跑一个 Linux 系统很慢，不推荐。
- 就算走路线 1/2，`跑.py` 里 `tempfile.mktemp()` 默认落到 `/tmp`、违反你「禁用 /tmp」的约定，仍要改成持久目录；`LYC=/tmp/lyc` 也要改。这属于必改，不是可选项。

---

## 三、和我上一轮的判断怎么对上

上一轮我按你「win开起来了Linux就不要了」理解成**弃用 Linux**，所以走了纯 Windows：装 ziglang、编出 `gfx.exe`、把 8 类 Win 移植点修掉，`-bin` 已经能直出 `gfx2.bin`。那条路没白走，成果都在 `outputs/gfxwin/`。

但如果你现在的意思是「Linux 可以用」，那**路线 1 更省事**：装完 Ubuntu 就能直接复用 `宿主64.s` + `as/ld` 原流程，省掉「写 Windows 宿主运行时 + 加载器回填 22 个外部符号」这一整块。两条路不冲突，Win 工作台可以留着当备份。

**自举本身仍未完成**：8 块逻辑一块没补，`gfx2 == gfx3` 没走到。装 Linux 解决的是「能跑、能验证」，不解决「代码还没写完」。

---

## 四、下一步给个短指令

- 「**放行 WSL**」→ 你在安全中心移除黑名单后说一声，我装 Ubuntu（WSL1）并验 `gcc/as/ld`，再把 `跑.py` 的 `/tmp` 改掉，接着逐块补 8 块。
- 「**起真机**」→ 你把 `192.168.1.15` 的 22 端口打开，我 ssh 过去按原流程跑。
- 「**继续纯 Windows**」→ 我写 Windows 宿主 + 加载器，验收标准是 `gfx2.bin` 能生成含 `MARK204` 的 `新清单999.txt`。
- 「**VM**」→ 你先开 BIOS VT-x，我再装 VirtualBox。

参考文档：`outputs/纯Windows-环境打通报告.md`（Win 工作台实测）、`outputs/纯Windows-卦方落地方案.md`、`outputs/卦方归档/`（待传包）。
