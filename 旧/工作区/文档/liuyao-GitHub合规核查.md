# HunDunOS 旧 lyc / liuyao 仓库 GitHub 规则合规核查

核查时间：2026-11-17 18:3x
核查对象：`github.com/HunDunOS/liuyao`（旧 lyc 所在仓库）、连同 `HunDunOS/HunDunOS`、`HunDunOS/wuxing`
核查方式：GitHub REST API 实取仓库元数据 + 逐文件抓取 + 官方政策原文比对，非推测

---

## 一、结论

**没有违反 GitHub 平台规则。** 按 GitHub《Acceptable Use Policies》11 条逐条过，零命中；《Terms of Service》对公开仓库的唯一硬要求（他人可查看 / 可 fork）也满足。

**但存在一个真实的开源合规缺陷**（不是平台违规，是许可问题）：

> 仓库根目录**没有 LICENSE 文件**，GitHub 判定 `license = None`；而源码里 `lyc.c` 第 5 行写的是 `SPDX-License-Identifier: Apache-2.0`，同一账号下 `HunDunOS/HunDunOS` 却是 **GPL-2.0**。而 Apache-2.0 与 GPL-2.0 **不兼容**。

---

## 二、GitHub AUP 11 条逐条核对

| # | AUP 条款 | 是否命中 | 依据 |
|---|---------|---------|------|
| 1 | 遵守法律法规 | 否 | 纯编译器源码 + 语言规范文档，无违法内容 |
| 2 | 用户安全（淫秽/诽谤/歧视/骚扰/暴力/虚假信息/离题） | 否 | 无任何此类内容；六爻、八卦属传统文化符号，不构成敏感内容 |
| 3 | 知识产权·真实性·隐私（侵权/破解许可密钥/冒充/他人隐私） | 否（有瑕疵，见第三节） | 全部源码为原创，无第三方版权头、无破解工具、无他人个人信息 |
| 4 | 垃圾信息与不真实活动（刷量/挖矿/刷星/钓鱼） | 否 | 无自动化行为；star 1、fork 0，无异常 |
| 5 | 站点访问与安全（恶意软件/攻击基础设施） | 否 | `测试/simple` 等 4 个 1.3MB ELF 是本地自产的测试程序，不是恶意样本；无 C2、无载荷投放 |
| 6 | 服务使用限制 | 否 | 正常使用 |
| 7 | 信息使用限制（爬取滥用） | 否 | 无 |
| 8 | 隐私 | 否 | 未收集数据 |
| 9 | 过量带宽 | 否 | 仓库 1417 KB |
| 10 | 广告 | 否 | README 内无推广、无引流链接 |
| 11 | 用户保护 | 否 | 无损害他人行为 |

**账号层面**：`HunDunOS`（id 337293643）3 个公开仓库，无 `disabled`、无 `archived`、无未结 issue。没有被限制的迹象。

---

## 三、真实问题清单（合规瑕疵，非平台违规）

### 问题 1｜许可证缺失 + 自相矛盾（最重要）

实取证据：

| 仓库 | GitHub 判定 license | 源码内声明 |
|------|---------------------|-----------|
| `HunDunOS/HunDunOS` | **GPL-2.0** | 根目录有 LICENSE（GPL v2, June 1991 全文） |
| `HunDunOS/liuyao` | **None** | `lyc.c:5` = `SPDX-License-Identifier: Apache-2.0`（远端 87742 字节版本一致） |
| `HunDunOS/wuxing` | **None** | 无任何 SPDX / 版权头 |

`liuyao` 仓库内除 `lyc.c` 外，`编码器.c`、`lyc_self.ly`、`宿主/宿主64.s`、`工具/*.py`、所有 `.md` **全无许可声明**。

两个后果：

**(a) 法律默认态 —— 别人不能用**
GitHub 官方原文：「without a license, the default copyright laws apply, meaning that you retain all rights to your source code and **no one may reproduce, distribute, or create derivative works from your work**」。同时 ToS 允许他人查看和 fork。所以现状是：**能看、能 fork、但不能合法使用**。你在 MANIFEST / README 里没有任何「开源」承诺，别人也不该当作开源项目用。

**(b) 与 HunDunOS 主仓冲突**
FSF 对 Apache-2.0 的判定原文：「this license is **not compatible with GPL version 2**, because it has some requirements that are not in that GPL version. These include certain **patent termination and indemnification provisions**」。Apache-2.0 兼容 GPLv3，不兼容 GPLv2。

也就是说：`lyc.c`（Apache-2.0）如果与 `HunDunOS-main`（GPL-2.0-only）**合并分发**（例如把 lyc 生成的产物、或 lyc 源码放进 OS 仓库一起发），构成许可冲突。这不是 GitHub 会主动处罚的事，但一旦有人投诉或被下游采用，链路会断。

注意：`lyc.c` 头部同一段注释里还写着「输出：i386 汇编 → Multiboot1 内核 ELF」，与 v0.2.0 实际的 x86-64 + `宿主64.s` 不一致，是旧注释残留。

### 问题 2｜仓库被 GitHub 识别成 LilyPond（乐谱语言）

实取：`language = LilyPond`。

原因：`.ly` 是 LilyPond 乐谱格式的官方扩展名，GitHub 的 linguist 按扩展名统计，`lyc_self.ly` / 全部测试 `.ly` 把整仓语言统计拉到了 LilyPond。后果是搜索、topic 推荐、语言筛选全部落到音乐类项目里，跟编译器毫无关系。

修法（不违规，纯展示修正）：根目录加 `.gitattributes`：

```
*.ly  linguist-language=C
*.六爻 linguist-language=C
```

### 问题 3｜二进制产物入库 + .gitignore 漏项

远端 `测试/` 实取：

| 文件 | 大小 | 说明 |
|------|------|------|
| `读文件` | 1,321,728 | 无扩展名 ELF |
| `参数` | 1,321,696 | 无扩展名 ELF |
| `simple` | 1,321,696 | 无扩展名 ELF |
| `t` | 1,321,632 | 无扩展名 ELF |
| `sedrwZ0JA` | 0 | 乱名空文件 |

四个 ELF 合计约 5.3 MB，是整个仓库体积（1417 KB 压缩后）的绝对主体。

`.gitignore` 已有 `*.o *.o.* *.s *.bin *.elf *.img`，但**漏了**：无扩展名的可执行文件、`工具/__pycache__/`、`构建/中间/`。本地 `工具/__pycache__/小链接.cpython-312.pyc`、`构建/中间/宿主64.{o,elf,bin}` 都在树里。

是否违规：**不违规**。GitHub 限制是单文件 100 MiB 硬限、仓库建议 <1 GB、>5 GB 会主动联系。1417 KB 完全安全。属于仓库卫生问题。

### 问题 4｜本地 README 标点表过时（远端已修正）

| 位置 | `04` | `05` | `06` | `07` |
|------|------|------|------|------|
| 你最新规范 | `、` | `;` | `@` | `^` |
| 本地 `C:/hundunOS/hundun/liuyao/README.md` | `'` | `;` | `/` | `\` |
| 远端 `main:README.md` | `'`（并说明 03/04 各自成对） | `;` | `@` | `^` |

远端已改对，本地快照是旧的。不是问题，只是提醒：本地那份别拿去覆盖远端。

---

## 四、「旧 lyc」的特别提示

`MANIFEST.md` 第 27 行：

```
| lyc_old.c | v0.1.x | 旧版 | 32位 | ❌ 已废弃(32位+指令不全) |
```

当前仓库树里**已经没有** `lyc_old.c`（本地和远端都查了）。

但**删文件不等于删历史**。如果 `lyc_old.c` 曾经提交过，它仍在 git 历史里，任何人 `git log` 都能取回。如果旧版里含：不该公开的路径、内网地址、别人的代码、旧许可声明 —— 历史里全都还在，需要 `git filter-repo` 才能真正清除。

这一项我**没有**去翻提交历史（需要你确认是否要查）。本地 `liuyao/` 目录本身不是 git 仓库（无 `.git`），无法从本地验证历史。

---

## 五、无问题项（已实测排除）

- **凭据泄露**：全仓 grep `BEGIN (RSA|OPENSSH|PRIVATE)`、`api_key`、`secret`、`token`、`password`、`ghp_` —— 只命中 `lyc.c` 里的词法 `token` 变量名和 `.ly` 里的 `dtt/dth/dtz` 类型名，**无真实密钥**。
- **恶意代码**：无网络外连、无反弹 shell、无加密行为；4 个 ELF 是本地编译器产物。
- **政治敏感**：无。六爻 / 八卦 / 五行属传统文化范畴。
- **侵权**：全部源码自带原创结构，无第三方 copyright 头，无 GPL 代码片段混入。
- **中文命名**：GitHub 完全支持 Unicode 文件名与路径，`学/`、`文档/`、`规范_六爻指令集_SPEC_v1.0.txt` 均正常显示，**不构成违规**。
- **仓库可用性**：`private=false`、`disabled=false`、`archived=false`、`has_issues=true`、`open_issues_count=0`。

---

## 六、建议动作（不打勾也能继续用，但要合规就得做）

1. **统一定许可**（关键）。两条路选一条：
   - 全套 **GPL-2.0-only**，与 `HunDunOS-main` 一致 → 必须把 `lyc.c` 里的 `Apache-2.0` 改掉（Apache-2.0 → GPLv2 不能单向兼容，只能由你作为版权人重新授权）
   - 全套 **GPL-3.0** → Apache-2.0 可与之共存，但 `HunDunOS-main` 的 GPLv2-only 也要一起动
   - 或全套 **Apache-2.0** → `HunDunOS-main` 要跟着改
2. 每个仓库根目录放 `LICENSE`，README 补 `## 许可证` 一段（GitHub 靠 LICENSE 文件自动判定，写在 README 里不显示徽标）。
3. 加 `.gitattributes` 修 linguist 语言识别。
4. `.gitignore` 补：无扩展名可执行文件、`__pycache__/`、`构建/中间/`；把 4 个 1.3MB ELF 从当前树移除（历史体积另算）。
5. 若要彻底清历史里的旧 `lyc_old.c` 与大二进制，用 `git filter-repo`，**改历史前先整仓备份**。

---

## 七、一句话回复

不违规，GitHub 不会因为这个封你。但你 `liuyao` 和 `wuxing` 两个仓库**没有 LICENSE**，而 `lyc.c` 自称 Apache-2.0、主仓是 GPL-2.0，这两个许可天生打架 —— 这是唯一需要真处理的事。

---

# 八、处理记录（2026-11-17 18:50–19:10，已完成）

上面的问题已经按用户决策处理完毕。

## 用户决策

- 「lyc 是过去，gfx 是现在」
- 「lyc 给他全部扬掉」
- 「gfx 仓库改名为 guafang」
- 许可证：「GPL-2.0，跟 Linus 一样的」→ 即 `GPL-2.0-only`，与 `HunDunOS-main` 第 696 行的既有选择一致（「选 v2 only 不选 v2+：跟 Linux 内核一样，不让第三方拿 GPLv3 的额外条款来约束本项目」）

## 执行结果

| 项 | 状态 | 说明 |
|---|------|------|
| 仓库改名 | ✅ | `HunDunOS/liuyao` → **`HunDunOS/guafang`**，旧链接由 GitHub 自动重定向 |
| 旧 lyc 内容 | ✅ 已移除 | 72 个跟踪文件全删（-15619 行） |
| 卦方源码 | ✅ 已入库 | `gfx.c` / `enc.c` / `bootstrap.gf` / `卦方指令集.md` / `宿主64.s` / `run_win.py` / `tests/`（40 用例） |
| LICENSE | ✅ 已加 | `GPL-2.0-only` 全文，GitHub 已识别为 `GPL-2.0` |
| `lyc.c` 的 Apache-2.0 | ✅ 已改 | 旧头部整块替换为卦方头 + `SPDX-License-Identifier: GPL-2.0-only` |
| 仓库描述 / topics | ✅ 已更新 | `卦方 Guafang —— 64 六爻指令 + 20 方位，x86-64 原生编译器，正在自举` |
| `.gitattributes` | ✅ 已加 | `* -text` 保逐字节对拍；`*.gf linguist-language=C` |
| 语言识别 | ⏳ 待刷新 | `languages` API 仍返回旧提交缓存：C 119765 = 旧 `lyc.c` 87742 + `编码器.c` 32023（精确吻合）；LilyPond 203693 = 旧 `.ly` 总和。GitHub 后台统计未重跑，`.gitattributes` 已就位，等它刷新 |
| git 历史 | ⚠️ 未重写 | 仓库 size 仍 1417 KB，旧 lyc 与 4 个 1.3 MB ELF 仍在历史对象里，`git clone` 全历史仍可取回。要彻底清需 orphan 分支 + force push 或 `git filter-repo` |

## 提交信息

- commit `f04f24e`：116 files changed, 4945 insertions(+), 15619 deletions(-)
- 备份：`outputs/卦方归档/liuyao-全备份-20261117.zip`（106 KB / 87 文件），改造前全仓快照，可回退

## 改后验证

用 zig cc 编译改后的 `gfx.c`（292864 B），与旧 `gfx.exe` 各编一次 `bootstrap.gf`：

- 双方产物均 **16799 行**
- `diff` 结果**只有第 1 行不同**（生成头注释从「由 六爻(liuyao) 编译器 lyc 生成」改成「由 卦方(Guafang) 编译器 gfx 生成」）
- 其余 16798 行完全一致 → 注释与头部修改未影响任何代码生成逻辑

## 安全事项

用户在对话中直接提供了 classic PAT（`ghp_` 开头，scope = `repo`）。该 token 已用于本次操作，**必须立即撤销并重新生成**：

1. 打开 https://github.com/settings/tokens
2. 找到对应 token → Delete
3. 重新 Generate new token，只勾必要 scope
4. 新 token 不要贴进任何对话；需要批量操作时让工具在本机读取环境变量
