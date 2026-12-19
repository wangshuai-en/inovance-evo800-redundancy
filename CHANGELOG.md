# Changelog

本项目遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/) 的基本格式（主版本.次版本.修订号）。

## v1.1.0 — 2026-12-19

按用户要求继续从汇川官网补充官方资料，并把技能从“冗余知识”扩展到“冗余 + iFA 编程基础 + Hi80 配套 IO”。

### 新增

- **`references/ifa-programming-basics.md`**：基于官方 iFA 信息系统中文 A20（官网“编程手册”分类）的编程入口地图。覆盖变量作用域（全局/SYS_VAR、本地、临时、静态、输入输出等）、程序块 PRG/FB/FUN/METH、LD/ST/CFC/SFC 的定位与创建限制、任务配置、编译、下载/在线、调试/仿真注意和章节页码。
- **`references/hi80-io.md`**：EVO800 配套 Hi80 分布式 IO 的系统概述、组件、EtherNet/IP 速率/规格/拓扑、iFA 组态步骤、诊断/热插拔、手册冲突和全部 22 份技术手册索引；另记录了 1 份加密保修卡（不解析）。
- 关键编程提醒：标准 EVO800 的 iFA §9.1 教的是 LD/ST/CFC/SFC（SFC 仅 FB 类型支持）；FBD/功能块图出现在安全 PLC 章节，勿混。程序不分配到任务既不运行也不被编译检查；EVO800 冗余任务仅支持周期/惯性滑行、优先级 0–15、不支持专家模式；手册还明确指出冗余模式与单机模式的任务行为差异。[IFA-CN p326–409、p486–492、p709；CM p23]
- Hi80 关键口径：`Hi80-RTU-EIP` 和 `Hi80-RTU-EIP-B00` 设备手册的 A/B 主备灯注明“暂不支持冗余”，原版基线的官方快速入门 §4.2.2（QS p62–63、ALL p111）也已有该提醒，v1.0 未单独强调；而 H80SYS p79 仍有冗余通信接口 LED 文字——列为待汇川确认的冲突，并明确“EVO800 CPU 冗余不等于 Hi80 通信接口/IO 通道冗余”。[H80EIP p18；H80EIP-B p19；QS p62–63；H80SYS p79]
- `scripts/search-docs.ps1` 新增 `-Scope Hi80`，`All` 现在包括 EVO800 + Hi80 + iFA；新增 `-Hi80DocRoot`、`INOVANCE_HI80_DOCS`、`library.local.json:hi80DocRoot` 及 `docs\Hi80` 默认位置。原有 EVO800/iFA 用法保持兼容。
- `README.md`、`docs/使用说明.md`、`docs/library.local.example.json`、`SKILL.md`、`source-index.md`、`learning-path.md`、`system-and-selection.md`、`configuration-and-commissioning.md` 同步更新到 v1.1.0；新增 Gitee 镜像地址。
- 官网核对与归档补充（资料库不在仓库内）：复核 EVO800 productId=765 当前68条清单，补下载旧版 `iFA Evolution-V1.5.2.5.exe`（1,422,071,176字节，签名 Valid，Inovance）；从配套 Hi80 productId=805 下载新增23份 PDF（22份技术手册1226页 + 1份保修卡；约515.8MB），与 EVO800 页重复的文档未重复保存。5份 CE/GB40050 证书因官网下载接口要求登录，未下载，也不是手册正文依据。技能仓库仍不含任何厂商 PDF。

### 未验证 / 边界

- 没有实际安装/运行 iFA，也没有用真实 EVO800/Hi80 硬件验证；编程参考为手册路径地图，不替代完整语法/指令教程和现场调试。
- iFA 手册提到 PLC 仿真/PLCSIM 模式，但没有在该节确认 EVO800 冗余系统可完整仿真；技能已标注需验证，不承诺可用。
- 证书文件、Hi80 EPLAN/CAD、重复的 iFA 安装包未纳入本版技能；它们不影响已验证的手册引用。
- v1.0.x 的全部边界（EVO810 不支持双机架冗余、20ms 表述冲突、双光纤全断不切换、下载仅主机、未做实机试验等）继续有效。

## v1.0.0 — 2026-12-19

首个公开发行版。

### 新增

- `SKILL.md`：汇川 EVO800 系列大型冗余 PLC 的中文学习 + 工程使用工作流、证据分级规则与安全/适用范围边界。
- `references/source-index.md`：基于汇川官网公开资料的 2026-12-19 版手册基线、文档代码/版本/页数与引用规则。
- `references/system-and-selection.md`：EVO810/EVO820 型号边界、主备冗余、电源/机架/光模块/光纤、BOM、DLR/PRP 与常见误判。
- `references/configuration-and-commissioning.md`：iFA Evolution 冗余工程组态、IP、下载、上电 LED/系统状态、调试与切换注意。
- `references/diagnostics-and-maintenance.md`：LED、故障码、诊断流程、更换模块、固件升级与日志导出。
- `references/ifa-operations.md`：冗余下载、主备状态监控、DLR/PRP 监视设置、冗余功能块。
- `references/learning-path.md`：从零学习路线与自测问题。
- `references/acceptance-checklist.md`：调试/切换验收记录表模板。
- `scripts/search-docs.ps1` + `scripts/pdf_text_cache.py`：在本地官方 PDF 中按关键词定位 PDF 页码的离线工具；支持 `pdftotext` / `pypdf`，自动缓存。
- 公开发布整理：移除内部目录/项目名称，增加本机手册配置方式（`library.local.json`，不入库）、README、LICENSE、`.gitignore`。
- 检索脚本缓存键改为含文件名/大小/修改时间，避免同文档号不同版本混用缓存；`pdftotext` 可用时不强制 Python 安装 pypdf。

### 已核对的硬边界

- EVO810 系列不支持双机架 CPU 冗余，需 EVO820 系列。
- 最小双机架套件、电源冗余机架、光模块/光纤数量与指定型号要求按对应设备手册/选型手册。
- 手册对切换时间有“最快可达 20ms”和表格“≥20ms”两种写法并附条件，公开版保留说明、不写成保证值。
- 双路同步光纤全断不切换、只失去冗余；冗余下载只能选主机；固件升级注意事项等见各参考文件。

### 未包含 / 未验证

- 不附带厂商 PDF 或安装包。
- 未在真实 PLC 或实际 iFA Evolution 安装环境中组态、下载、切换、接线验证；不构成现场验收或安全认证。

### 公开发布前整理

- v1.0.0 去除了内部项目/目录引用，手册检索改为：技能内 `docs\`、`-DocRoot`、环境变量或本机未跟踪的 `library.local.json`。
