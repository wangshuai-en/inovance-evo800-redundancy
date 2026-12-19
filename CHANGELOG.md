# Changelog

本项目遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/) 的基本格式（主版本.次版本.修订号）。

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
