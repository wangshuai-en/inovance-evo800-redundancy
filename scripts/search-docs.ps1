#Requires -Version 5.1
<#
.SYNOPSIS
    在本地汇川 EVO800 / 配套 Hi80 / iFA 官方 PDF 中按关键词定位 PDF 页码。

.DESCRIPTION
    只读原始 PDF，不改手册。首次搜索某份 PDF 时用 pdftotext（若找到）或
    pypdf 提取文本到 %TEMP%\inovance-evo800-redundancy-cache（仅本机临时缓存）。
    返回格式：[代码 pPDF页码] 包含关键词的片段。多关键词用空格分隔（AND）。
    本技能不附带厂商 PDF；请先从官方渠道下载并放到下方任一位置。

    找 EVO800 手册的顺序：
      1. -DocRoot 参数
      2. 环境变量 INOVANCE_EVO800_DOCS
      3. 技能目录下 library.local.json 的 evo800DocRoot（本机私有配置，已被 .gitignore）
      4. 技能目录下 docs\EVO800、docs、manuals 等标准位置
      DocRoot 可以是包含 12 份 PDF 的目录，或包含 01_手册与选型资料 子目录的上层目录。

    找 Hi80 手册的顺序：
      1. -Hi80DocRoot 参数
      2. 环境变量 INOVANCE_HI80_DOCS
      3. 技能目录下 library.local.json 的 hi80DocRoot
      4. 技能目录下 docs\Hi80、docs 等标准位置
      目录需含 19012789-*.pdf；也可指向其上层（自动进入 01_手册与选型资料）。

    找 iFA 中文手册的顺序：
      -IfaManual 参数 → 环境变量 INOVANCE_IFA_MANUAL → library.local.json 的 ifaManual
      → 技能目录 docs\ 下递归查找 iFA信息系统-中文*.pdf

.PARAMETER Query
    关键词；中文如 "光纤"、"强制切换"；英文如 "GetSystemRedundancyMode"。

.PARAMETER Scope
    EVO800 = 12 份 EVO800 独立手册（默认）；Hi80 = docs\Hi80 或 -Hi80DocRoot 下的
    Hi80 配套手册（需至少含 19012789-*.pdf）；iFA = iFA 中文信息系统手册（5174页）；
    All = EVO800 + Hi80 + iFA。

.PARAMETER DocRoot
    可选：EVO800 PDF 所在目录（含 19012752-*.pdf，或其上层含 01_手册与选型资料）。

.PARAMETER Hi80DocRoot
    可选：Hi80 PDF 所在目录（含 19012789-*.pdf，或其上层含 01_手册与选型资料）。

.PARAMETER IfaManual
    可选：iFA 中文手册 PDF（iFA信息系统-中文_A20_20261216.pdf）的路径。

.PARAMETER PythonPath
    可选：Python 3。默认依次找 DSH 自带运行时、PATH 的 python / python3。
    有 pdftotext 时只需 Python 标准库；没有 pdftotext 时需要该 Python 已安装 pypdf。

.PARAMETER PdftotextPath
    可选：pdftotext.exe。默认找 PATH 或 Git for Windows 自带副本；没有则回退 pypdf。

.PARAMETER Limit
    最多返回匹配页数，默认30。

.PARAMETER Context
    每个命中片段前后取多少字符，默认100。

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File search-docs.ps1 -Query "光纤"
    powershell -NoProfile -ExecutionPolicy Bypass -File search-docs.ps1 -Query "暂不支持冗余" -Scope Hi80
    powershell -NoProfile -ExecutionPolicy Bypass -File search-docs.ps1 -Query "GetSystemRedundancyMode" -Scope iFA
    powershell -NoProfile -ExecutionPolicy Bypass -File search-docs.ps1 -Query "冗余 切换" -DocRoot "D:\汇川资料\01_手册与选型资料"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Query,
    [ValidateSet('EVO800', 'Hi80', 'iFA', 'All')][string]$Scope = 'EVO800',
    [string]$DocRoot,
    [string]$Hi80DocRoot,
    [string]$IfaManual,
    [string]$PythonPath,
    [string]$PdftotextPath,
    [int]$Limit = 30,
    [int]$Context = 100
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$skillRoot = Split-Path $PSScriptRoot -Parent
$helper = Join-Path $PSScriptRoot 'pdf_text_cache.py'

$localConfig = $null
$localConfigPath = Join-Path $skillRoot 'library.local.json'
if (Test-Path -LiteralPath $localConfigPath -PathType Leaf) {
    try { $localConfig = Get-Content -LiteralPath $localConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json }
    catch { Write-Warning ("library.local.json 无法读取，已忽略：" + $_.Exception.Message) }
}

function Resolve-SkillPath([string]$PathText) {
    if ([string]::IsNullOrWhiteSpace($PathText)) { return $null }
    if ([IO.Path]::IsPathRooted($PathText)) { return [IO.Path]::GetFullPath($PathText) }
    return [IO.Path]::GetFullPath((Join-Path $skillRoot $PathText))
}

function Test-DocRoot([string]$PathText) {
    if ([string]::IsNullOrWhiteSpace($PathText)) { return $false }
    if (-not (Test-Path -LiteralPath $PathText -PathType Container)) { return $false }
    return @(Get-ChildItem -LiteralPath $PathText -Filter '19012752-*.pdf' -File -ErrorAction SilentlyContinue).Count -gt 0
}

function Test-Hi80Root([string]$PathText) {
    if ([string]::IsNullOrWhiteSpace($PathText)) { return $false }
    if (-not (Test-Path -LiteralPath $PathText -PathType Container)) { return $false }
    return @(Get-ChildItem -LiteralPath $PathText -Filter '19012789-*.pdf' -File -ErrorAction SilentlyContinue).Count -gt 0
}

function Get-ShortHash([string]$Text) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '').Substring(0, 16).ToLowerInvariant()
    } finally { $sha.Dispose() }
}

# ---------- 定位 EVO800 手册目录（仅 EVO800 / All 范围需要） ----------
$needEvo800 = ($Scope -eq 'EVO800' -or $Scope -eq 'All')
$needHi80 = ($Scope -eq 'Hi80' -or $Scope -eq 'All')
$needIfa = ($Scope -eq 'iFA' -or $Scope -eq 'All')
if ($needEvo800 -and -not $DocRoot) {
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($env:INOVANCE_EVO800_DOCS) { $candidates.Add($env:INOVANCE_EVO800_DOCS) }
    if ($localConfig -and $localConfig.evo800DocRoot) { $candidates.Add([string]$localConfig.evo800DocRoot) }
    foreach ($rel in @('docs\EVO800', 'docs\EVO800\01_手册与选型资料', 'docs\01_手册与选型资料', 'docs', 'manuals\EVO800', 'manuals')) {
        $candidates.Add((Join-Path $skillRoot $rel))
    }
    foreach ($cand in $candidates) {
        $resolved = Resolve-SkillPath $cand
        if (-not $resolved) { continue }
        if (Test-DocRoot $resolved) { $DocRoot = $resolved; break }
        # 允许指向产品资料根目录（其下含 01_手册与选型资料）
        $sub = Join-Path $resolved '01_手册与选型资料'
        if (Test-DocRoot $sub) { $DocRoot = $sub; break }
    }
    if (-not $DocRoot) {
        throw '找不到 EVO800 手册目录。请把官方 PDF 放到技能目录 docs\EVO800\，或用 -DocRoot 指定含 19012752-*.pdf 的目录（也可设置环境变量 INOVANCE_EVO800_DOCS）。本仓库不附带厂商 PDF。'
    }
}
if ($needEvo800) {
    $DocRoot = Resolve-SkillPath $DocRoot
    if (-not (Test-DocRoot $DocRoot)) {
        $sub = Join-Path $DocRoot '01_手册与选型资料'
        if (Test-DocRoot $sub) { $DocRoot = $sub }
        else { throw "DocRoot 不像 EVO800 手册目录（缺少 19012752-*.pdf）：$DocRoot" }
    }
}

# ---------- 定位 Hi80 配套手册目录（仅 Hi80 / All 范围需要） ----------
if ($needHi80 -and -not $Hi80DocRoot) {
    $h80Candidates = New-Object System.Collections.Generic.List[string]
    if ($env:INOVANCE_HI80_DOCS) { $h80Candidates.Add($env:INOVANCE_HI80_DOCS) }
    if ($localConfig -and $localConfig.hi80DocRoot) { $h80Candidates.Add([string]$localConfig.hi80DocRoot) }
    foreach ($rel in @('docs\Hi80', 'docs\Hi80\01_手册与选型资料', 'docs\01_手册与选型资料', 'docs', 'manuals\Hi80', 'manuals')) {
        $h80Candidates.Add((Join-Path $skillRoot $rel))
    }
    foreach ($cand in $h80Candidates) {
        $resolved = Resolve-SkillPath $cand
        if (-not $resolved) { continue }
        if (Test-Hi80Root $resolved) { $Hi80DocRoot = $resolved; break }
        $sub = Join-Path $resolved '01_手册与选型资料'
        if (Test-Hi80Root $sub) { $Hi80DocRoot = $sub; break }
    }
    if (-not $Hi80DocRoot) {
        throw '找不到 Hi80 手册目录。请把官方 PDF 放到技能目录 docs\Hi80\，或用 -Hi80DocRoot 指定含 19012789-*.pdf 的目录（也可设置环境变量 INOVANCE_HI80_DOCS）。只搜 EVO800 时请用 -Scope EVO800。'
    }
}
if ($needHi80) {
    $Hi80DocRoot = Resolve-SkillPath $Hi80DocRoot
    if (-not (Test-Hi80Root $Hi80DocRoot)) {
        $sub = Join-Path $Hi80DocRoot '01_手册与选型资料'
        if (Test-Hi80Root $sub) { $Hi80DocRoot = $sub }
        else { throw "Hi80DocRoot 不像 Hi80 手册目录（缺少 19012789-*.pdf）：$Hi80DocRoot" }
    }
}

# ---------- 定位 iFA 中文手册 ----------
if (-not $IfaManual -and $needIfa) {
    $ifaCandidates = New-Object System.Collections.Generic.List[string]
    if ($env:INOVANCE_IFA_MANUAL) { $ifaCandidates.Add($env:INOVANCE_IFA_MANUAL) }
    if ($localConfig -and $localConfig.ifaManual) { $ifaCandidates.Add([string]$localConfig.ifaManual) }
    if ($ifaCandidates.Count -eq 0) {
        foreach ($base in @((Join-Path $skillRoot 'docs'), (Join-Path $skillRoot 'manuals'))) {
            if (Test-Path -LiteralPath $base -PathType Container) {
                foreach ($f in (Get-ChildItem -LiteralPath $base -Recurse -File -Filter 'iFA信息系统-中文*.pdf' -ErrorAction SilentlyContinue)) {
                    $ifaCandidates.Add($f.FullName)
                }
            }
        }
    }
    foreach ($cand in $ifaCandidates) {
        $resolved = Resolve-SkillPath $cand
        if ($resolved -and (Test-Path -LiteralPath $resolved -PathType Leaf)) { $IfaManual = $resolved; break }
    }
    if (-not $IfaManual) {
        throw '找不到 iFA 中文手册。请把它放到技能目录 docs\ 下，或用 -IfaManual 指定 iFA信息系统-中文_A20_20261216.pdf 的路径（也可设 INOVANCE_IFA_MANUAL），或把 -Scope 设为 EVO800 / Hi80。'
    }
}
if ($IfaManual) { $IfaManual = Resolve-SkillPath $IfaManual }

# ---------- 可选 pdftotext 快引擎 ----------
if (-not $PdftotextPath) {
    $cmd = Get-Command pdftotext -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $PdftotextPath = $cmd.Source }
    else {
        $git = Get-Command git -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($git) {
            $gitRoot = Split-Path (Split-Path $git.Source -Parent) -Parent
            foreach ($rel in @('ucrt64\bin\pdftotext.exe', 'mingw64\bin\pdftotext.exe', 'usr\bin\pdftotext.exe')) {
                $try = Join-Path $gitRoot $rel
                if (Test-Path -LiteralPath $try -PathType Leaf) { $PdftotextPath = $try; break }
            }
        }
    }
}

# ---------- 定位 Python ----------
if (-not $PythonPath) {
    $pyCandidates = New-Object System.Collections.Generic.List[string]
    if ($env:INOVANCE_PYTHON) { $pyCandidates.Add($env:INOVANCE_PYTHON) }
    $cmd = Get-Command python -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $pyCandidates.Add($cmd.Source) }
    $cmd = Get-Command python3 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $pyCandidates.Add($cmd.Source) }
    if ($env:DSH_HOME) { $pyCandidates.Add((Join-Path $env:DSH_HOME 'dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe')) }
    $pyCandidates.Add((Join-Path $env:USERPROFILE '.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe'))
    $probe = if ($PdftotextPath) { 'import sys' } else { 'import pypdf' }
    foreach ($cand in $pyCandidates) {
        if (-not $cand -or -not (Test-Path -LiteralPath $cand -PathType Leaf)) { continue }
        try {
            & $cand -c $probe 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $PythonPath = $cand; break }
        } catch { }
    }
    if (-not $PythonPath) {
        if ($PdftotextPath) { throw '找不到可用的 Python 3。请安装 Python 或用 -PythonPath 指定。' }
        throw '找不到可用的文本提取引擎：请安装 pdftotext，或安装 Python 3 + pypdf（pip install pypdf），也可用 -PythonPath / -PdftotextPath 指定。技能附带的 references/ 无需提取即可阅读。'
    }
}

$cacheDir = Join-Path ([IO.Path]::GetTempPath()) 'inovance-evo800-redundancy-cache'
if (-not (Test-Path -LiteralPath $cacheDir)) { [void](New-Item -ItemType Directory -Path $cacheDir -Force) }

$docs = New-Object System.Collections.Generic.List[object]
if ($needEvo800) {
    foreach ($f in (Get-ChildItem -LiteralPath $DocRoot -Filter '*.pdf' -File | Sort-Object Name)) {
        $codeMatch = [regex]::Match($f.Name, '^\d+')
        $code = if ($codeMatch.Success) { $codeMatch.Value } else { [IO.Path]::GetFileNameWithoutExtension($f.Name) }
        $docs.Add([pscustomobject]@{ Code = $code; File = $f })
    }
}
if ($needHi80) {
    # 19010446 是加密的产品保修卡，不是技术手册，跳过全文提取。
    foreach ($f in (Get-ChildItem -LiteralPath $Hi80DocRoot -Filter '*.pdf' -File | Where-Object { $_.Name -notlike '19010446-*' } | Sort-Object Name)) {
        $codeMatch = [regex]::Match($f.Name, '^\d+')
        $code = if ($codeMatch.Success) { $codeMatch.Value } else { [IO.Path]::GetFileNameWithoutExtension($f.Name) }
        $docs.Add([pscustomobject]@{ Code = $code; File = $f })
    }
}
if ($needIfa) {
    $docs.Add([pscustomobject]@{ Code = 'IFA-CN'; File = (Get-Item -LiteralPath $IfaManual) })
}

$terms = @($Query -split '\s+' | Where-Object { $_ })
if ($terms.Count -eq 0) { throw 'Query 不能为空。' }
$hits = 0
foreach ($doc in $docs) {
    # 缓存键包含文件名/大小/修改时间，避免同名文档号不同版本混用缓存。
    $stamp = '{0}|{1}|{2}' -f $doc.File.Name, $doc.File.Length, $doc.File.LastWriteTimeUtc.Ticks
    $cache = Join-Path $cacheDir ($doc.Code + '-' + (Get-ShortHash $stamp) + '.jsonl')
    $needExtract = $true
    if (Test-Path -LiteralPath $cache -PathType Leaf) {
        if ((Get-Item -LiteralPath $cache).LastWriteTimeUtc -ge $doc.File.LastWriteTimeUtc) { $needExtract = $false }
    }
    if ($needExtract) {
        Write-Host ("[extract] {0} ({1:N1} MB) -> cache ..." -f $doc.File.Name, ($doc.File.Length / 1MB))
        if ($PdftotextPath) { & $PythonPath $helper $doc.File.FullName $cache $PdftotextPath }
        else { & $PythonPath $helper $doc.File.FullName $cache }
        if ($LASTEXITCODE -ne 0) { Write-Warning ("提取失败：{0}；可跳过此文档。" -f $doc.File.Name); continue }
    }
    foreach ($line in [IO.File]::ReadLines($cache, [Text.Encoding]::UTF8)) {
        if (-not $line.Trim()) { continue }
        $rec = $line | ConvertFrom-Json
        $text = [string]$rec.text
        if (-not $text) { continue }
        $allMatch = $true
        foreach ($term in $terms) {
            if ($text.IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $allMatch = $false; break }
        }
        if (-not $allMatch) { continue }
        $first = $text.IndexOf($terms[0], [StringComparison]::OrdinalIgnoreCase)
        $start = [Math]::Max(0, $first - $Context)
        $len = [Math]::Min($text.Length - $start, ($Context * 2) + $terms[0].Length + 60)
        $snippet = ($text.Substring($start, $len) -replace '\s+', ' ').Trim()
        Write-Output ("[{0} p{1}] {2}" -f $doc.Code, $rec.page, $snippet)
        $hits++
        if ($hits -ge $Limit) { Write-Output ("... 已达到 -Limit {0}，可加关键词缩小范围或增大 Limit。" -f $Limit); return }
    }
}
if ($hits -eq 0) { Write-Output ("没有找到包含全部关键词 [{0}] 的页面。" -f ($terms -join ' AND ')) }
