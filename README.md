# 汇川 EVO800 系列大型冗余 PLC 助手

[![Agent Skill](https://img.shields.io/badge/Agent%20Skill-SKILL.md-blue)](#安装)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

一个通用的 Agent Skill（`SKILL.md`），面向 **汇川 EVO800 系列大型冗余 PLC** 的学习与工程使用。它把冗余架构、选型/BOM、iFA Evolution 编程基础与组态下载、切换调试、诊断维护、配套 Hi80 分布式 IO 要点和离线手册检索整理成可复用的工作流，并要求回答尽量附**官方手册文档号、PDF 页码、章节**。

> ⚠️ **非汇川官方发布。** 本项目为个人/工程学习整理，与汇川技术（INOVANCE）无隶属或背书关系。手册与商标归其权利人所有。用于实际项目时，以对应型号/固件/iFA 版本的官方手册和厂家确认为准；本技能未做实机试验，不替代现场安全评审和验收。

## 能做什么

- 判断 **EVO810 / EVO820** 哪个支持双机架 CPU 冗余，避免选错 CPU。
- 列双机架冗余最小 BOM、双电源冗余 BOM、冗余+PRP 参考配置，核对光模块/光纤/机架/冗余模块。
- 解释主备同步、IP 规则、切换条件、双光纤断等场景，以及 `REDM/REDS`、`EVO800-RM` 的 LED 含义。
- 按 iFA Evolution 官方手册给出建工程、组态、下载、强制切换的步骤清单。
- 讲清 iFA 编程基础：变量、PRG/FB/FUN、LD/ST/CFC/SFC 四种语言入口、任务配置、编译下载调试和 EVO800 冗余模式限制。
- 查配套 Hi80 分布式 IO：手册地图、EIP 通信/拓扑、iFA 组态要点、热插拔，以及“通信接口暂不支持冗余”的手册冲突提示。
- 按故障码、诊断信息、运行日志排查，提示维护/固件升级注意事项。
- 提供从零学习路线、调试/切换验收记录表、离线 PDF 关键词定位脚本。
- 对每条重要结论标 `🔵 手册原文（带引用）` / `🟡 推断` / `⚪ 建议` / `✅ 用户确认`，不把手册说法冒充现场实测。

**范围：** EVO800 系列冗余（EVO820 系列控制模块、EVO800-RM、RK 机架、PS-S3R5 电源、EVO800-CM-EN/PNM/DPM、iFA Evolution 中的冗余操作与编程基础）及官方配套的 Hi80 分布式 IO 手册要点。不直接覆盖 EVO500/700、EVO1000EF 安全 PLC、GL20、变频器/伺服等其他汇川产品。

## 安装

本仓库根目录就是技能目录，保持文件夹名为 `inovance-evo800-redundancy`。

**DSH（DeepSeek Harness）**：用户级目录 `~/.agents/skills/`（`~/.dsh/skills/` 也可）。

```powershell
git clone https://github.com/wangshuai-en/inovance-evo800-redundancy.git "$env:USERPROFILE\.agents\skills\inovance-evo800-redundancy"
```

国内镜像：`https://gitee.com/haoxiaocheng/inovance-evo800-redundancy`（与 GitHub 同步发布）。

**其他支持 `SKILL.md` 的 Agent**：把整个目录复制或克隆到对应技能目录。例如 Claude Code 用 `~/.claude/skills/`，Codex 用 `~/.codex/skills/`，WorkBuddy 用 `~/.workbuddy/skills/`。不需要安装 Python 包也能阅读技能正文；只有用离线 PDF 检索脚本时才需要下面的运行依赖。

没有 git 时也可以下载本仓库 ZIP（或 GitHub Releases 的 ZIP），解压后把 `inovance-evo800-redundancy` 整个文件夹放进技能目录，不要只放 `SKILL.md` 而丢掉 `references/` 和 `scripts/`。

装好后直接提需求即可（新会话或刷新技能目录后生效）：

- “用汇川 EVO800 冗余技能，列 EVO820 双机架冗余最小 BOM。”
- “冗余正常时主、备控制模块和 EVO800-RM 的灯分别怎么显示？”
- “主机故障、或者两根同步光纤全断，会不会切换？怎么从 iFA 看出来？”
- “按我的型号/固件/ iFA 版本给我一份切换验收记录表。”
- “EVO820 冗余工程能用哪些 iFA 编程语言？冗余模式任务/优先级有什么限制？”
- “Hi80 远程 IO 怎么在 iFA 里组态？通信接口 A/B 灯支持冗余吗？”

也可以显式点名技能：`用 inovance-evo800-redundancy 技能回答……`。

## 本地官方手册（不随仓库分发）

技能的摘要和页码索引可以离线直接用。若要让 AI **按关键词全文搜原手册、核对原文**，请通过[汇川官网 EVO800 产品页（productId=765）](https://www.inovance.com/portal/product/details?productId=765)及配套的[Hi80 产品页（productId=805）](https://www.inovance.com/portal/product/details?productId=805)自行下载对应版本的官方 PDF（可能需要登录/页面会更新，以官网为准）。EVO800 页“编程手册”分类下的 iFA 信息系统中文/英文 A20 也在本技能的知识基线中。

推荐放在技能目录下（`docs\` 已被 `.gitignore` 排除 PDF，不会被提交）：

```text
inovance-evo800-redundancy/
├── SKILL.md
├── README.md
├── LICENSE
├── CHANGELOG.md
├── references/
├── scripts/
└── docs/
    ├── 使用说明.md
    ├── library.local.example.json
    ├── EVO800/          ← 放 12 份独立 EVO800 PDF（19012752-*.pdf 等）
    │   ├── 19012752-SC_A03《...系统手册》.pdf
    │   └── ...
    ├── Hi80/            ← 放 Hi80 产品页的 22 份技术手册 PDF（可选，做远程 IO 时用）
    │   ├── 19012789-SC_A03《Hi80系列高性能分布式IO系统手册》.pdf
    │   └── ...
    └── iFA/             ← 放 iFA 中文信息系统手册
        └── iFA信息系统-中文_A20_20261216.pdf
```

然后试搜：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\search-docs.ps1 -Query "强制切换主备"
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\search-docs.ps1 -Query "暂不支持冗余" -Scope Hi80
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\search-docs.ps1 -Query "GetSystemRedundancyMode" -Scope iFA
```

也可不移动 PDF，直接用参数指定（或设环境变量 `INOVANCE_EVO800_DOCS` / `INOVANCE_HI80_DOCS` / `INOVANCE_IFA_MANUAL`）：

```powershell
.\scripts\search-docs.ps1 -Query "两根光纤" -DocRoot "D:\我的资料\EVO800\01_手册与选型资料"
.\scripts\search-docs.ps1 -Query "热插拔" -Scope Hi80 -Hi80DocRoot "D:\我的资料\Hi80\01_手册与选型资料"
.\scripts\search-docs.ps1 -Query "DLR 环网管理" -Scope iFA -IfaManual "D:\我的资料\iFA信息系统-中文_A20_20261216.pdf"
```

或者在技能根目录建一个不提交的 `library.local.json`（从 [docs/library.local.example.json](docs/library.local.example.json) 复制后改路径）。

**脚本依赖：** Windows PowerShell 5.1+ 与 Python 3。若系统有 `pdftotext.exe`（Git for Windows 自带的 `ucrt64\bin\pdftotext.exe` 也行），用它提取很快；没有时回退 `pypdf`（`pip install pypdf`）。首次搜索 EVO800 12 份 PDF 约 2–3 分钟，全文提取到 `%TEMP%\inovance-evo800-redundancy-cache` 后走缓存。更详细说明见 [docs/使用说明.md](docs/使用说明.md)。

## 目录结构

```text
SKILL.md                              主入口：触发范围、工作流、答题证据规则、硬边界
references/
  source-index.md                     官方文档代码→文件名/页数、引用规则、章节速查
  system-and-selection.md             架构、型号、BOM、电源/光纤、DLR/PRP、常见误判
  configuration-and-commissioning.md  iFA 冗余组态、下载、上电状态、调试验收
  diagnostics-and-maintenance.md      LED、故障码、排障流程、更换/固件升级
  ifa-operations.md                   iFA 冗余下载、主备监视、DLR/PRP、冗余 FB
  ifa-programming-basics.md           iFA 编程基础：变量/POU、LD/ST/CFC/SFC、任务、编译调试
  hi80-io.md                          配套 Hi80 远程 IO 手册地图、EIP/组态/热插拔/冗余口径冲突
  learning-path.md                    从零学习路线与自测问题（建议性质）
  acceptance-checklist.md             调试/切换验收记录表（可复制）
scripts/
  search-docs.ps1                     离线 PDF 关键词定位（PowerShell）
  pdf_text_cache.py                   按页提取文本缓存（pdftotext 优先，pypdf 回退）
docs/
  使用说明.md                         官方手册下载、放置、脚本配置
  library.local.example.json          本机路径配置示例（复制为根目录 library.local.json 使用）
```

## 知识基线与引用

v1.1.0 基于 2026-12-19 版官方资料整理：

- 12 份 EVO800 独立 PDF，共 1071 页（选型/快速入门/系统手册/控制/冗余/电源/机架/以太网扩展/PN/DP 等；详见 [references/source-index.md](references/source-index.md)）。
- iFA 信息系统中文 A20（20261216）5174 页（官网分类“编程手册”）；英文版 6097 页用于术语对照。本版新增编程基础参考，重点取变量/POU、四种语言、任务、编译/下载/调试。
- 22 份 Hi80 技术手册（独立手册页数合计1226 页；另有1份保修卡不解析），含系统手册、模块设备手册、模拟信号功能手册；另有未放正文的 `H80ALL` 合集。要点与全部代码见 [references/hi80-io.md](references/hi80-io.md)。
- 引用格式如 `[SYS p25 §1.4.2]`、`[QS p57 §3.5.3]`、`[IFA-CN p728 §9.8.5]`；`p` 是独立 PDF 页序（与页脚一致）。合集 `19012795` 页码不同，不能混用。

**几条一开始就应知道的硬边界：**

- EVO810、EVO810-A10、EVO810-A30 **不支持双机架 CPU 冗余**，也不能搭配冗余模块；要选 EVO820 系列。
- 最小双机架 CPU 冗余 = 2 机架 + 2 电源 + 2 个 EVO820 + 2 个 EVO800‑RM，还要按规则配 4 个指定光模块和 2 根光纤；电源冗余需另选 RK‑5R/RK‑7R 双电源机架并加倍电源模块。
- 手册标称切换时间“最快可达 **20ms**”，但系统手册表格又写“**≥20ms**”，并注明受 EIP 连接个数、同步数据量、CPU 负载（>80%）影响。不要把 20ms 写成无条件保证值；项目上按目标配置实测并找汇川确认口径。
- **两根冗余同步光纤全断时不会切换**：系统保持当前主备，但失去冗余状态并报警。
- 冗余下载只能选主机，备机随后自动同步；备机不能在冗余模式下在线下装/写入/强制。
- EVO800 标准程序手册列出的语言是 LD、ST、CFC、SFC；SFC 只能用功能块(FB)类型。FBD/功能块图属于安全 PLC 章节，别混到 EVO800 标准程序里。
- EVO800 冗余任务只支持“周期/惯性滑行”，优先级 0–15，不支持多核专家模式；没有分配到任务的程序不运行，也不被编译检查。
- Hi80 通信接口模块手册（标准型/基础型）标注 A/B 主备“暂不支持冗余”（原版官方快速入门 QS p62–63 §4.2.2、ALL p111 也已有此提醒），与 H80SYS p79 的 LED 文字有口径冲突，需向汇川确认；CPU 冗余 ≠ Hi80 接口冗余。
- 本技能是资料摘要与工作流，不是汇川官方文件。产品照片、手册原文、商标等归权利人所有；本仓库不包含官方 PDF。

## 更新与反馈

- 修改技能请改本仓库源文件；更新 `CHANGELOG.md` 和版本号，重要事实变更时同步更新引用页码。
- 如果你有新版本官方手册、型号或现场验证结果，欢迎提交 Issue / Pull Request，并注明**文档号、版本、页码或证据来源**。不要提交厂商 PDF 全文或未脱敏的项目资料。
- 不承诺任何设备可用性、切换时间、EMC/防爆认证或项目验收结论；这些必须按官方手册、实际配置和现场试验确认。

## License

原创技能说明、参考摘要与脚本采用 MIT License，见 [LICENSE](LICENSE)。MIT 不覆盖汇川商标、官方手册原文或任何第三方内容。
