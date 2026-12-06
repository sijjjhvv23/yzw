param(
    [ValidateSet('auto', 'git', 'http')]
    [string]$Source = 'auto',
    [string]$Branch = '',
    [switch]$Force,
    [switch]$SyncHtml,
    [switch]$SkipImages,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $repoRoot

$historyRelPath = 'data/mc-history.json'
$historyFullPath = Join-Path $repoRoot 'data\mc-history.json'
$historyHtmlFullPath = Join-Path $repoRoot 'history.html'
$rawAssetPrefix = 'https://raw.githubusercontent.com/sijjjhvv23/yzw/main/'
$remoteUrls = @(
    'https://raw.githubusercontent.com/sijjjhvv23/yzw/main/data/mc-history.json',
    'https://ojolm.icu/data/mc-history.json',
    'https://sijjjhvv23.github.io/yzw/data/mc-history.json'
)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Ensure-Tls12 {
    try {
        $tls12 = [System.Net.SecurityProtocolType]::Tls12
        if (([System.Net.ServicePointManager]::SecurityProtocol -band $tls12) -eq 0) {
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor $tls12
        }
    } catch {
        # Ignore if already configured or unsupported
    }
}

function Invoke-GitCapture {
    param(
        [Parameter(Mandatory = $true)][string[]]$ArgsList,
        [switch]$Binary
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'git'
    $quotedArgs = foreach ($arg in $ArgsList) {
        if ($arg -match '[\s"]') {
            '"' + ($arg -replace '"', '\"') + '"'
        } else {
            $arg
        }
    }
    $psi.Arguments = ($quotedArgs -join ' ')
    $psi.WorkingDirectory = $repoRoot
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    if (-not $Binary) {
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    }
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()

    $stderrTask = $proc.StandardError.ReadToEndAsync()
    if ($Binary) {
        $ms = New-Object System.IO.MemoryStream
        $proc.StandardOutput.BaseStream.CopyTo($ms)
        $proc.WaitForExit()
        $stderrText = $stderrTask.GetAwaiter().GetResult()
        $bytes = $ms.ToArray()
        $ms.Dispose()
        $proc.Dispose()
        return [pscustomobject]@{
            ExitCode = $proc.ExitCode
            Bytes    = $bytes
            StdErr   = $stderrText
        }
    } else {
        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $proc.WaitForExit()
        $stdoutText = $stdoutTask.GetAwaiter().GetResult()
        $stderrText = $stderrTask.GetAwaiter().GetResult()
        $exitCode = $proc.ExitCode
        $proc.Dispose()
        return [pscustomobject]@{
            ExitCode = $exitCode
            StdOut   = $stdoutText
            StdErr   = $stderrText
        }
    }
}

function Invoke-GitConsole {
    param([Parameter(Mandatory = $true)][string[]]$ArgsList)
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & git @ArgsList
        return $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

function Strip-Utf8Bom {
    param([string]$Text)
    if ($null -eq $Text) { return '' }
    if ($Text.Length -gt 0 -and $Text[0] -eq [char]0xFEFF) {
        return $Text.Substring(1)
    }
    return $Text
}

function Parse-HistoryJson {
    param(
        [Parameter(Mandatory = $true)][string]$JsonText,
        [Parameter(Mandatory = $true)][string]$OriginLabel
    )
    $clean = Strip-Utf8Bom $JsonText
    $trimmed = $clean.TrimStart()
    if (-not $trimmed.StartsWith('{')) {
        throw "$OriginLabel 返回内容不是 JSON 对象（可能为错误页或代理响应）。"
    }
    $obj = $clean | ConvertFrom-Json
    if ($null -eq $obj.eras -or @($obj.eras).Count -eq 0) {
        throw "$OriginLabel JSON 校验失败：缺少非空 eras 数组。"
    }
    if ($null -eq $obj.entries) {
        throw "$OriginLabel JSON 校验失败：缺少 entries 数组。"
    }
    return [pscustomobject]@{
        Text = $clean
        Data = $obj
    }
}

function Get-HistoryStats {
    param([Parameter(Mandatory = $true)]$Data)
    $entries = @($Data.entries)
    $eras = @($Data.eras)
    $eventCount = 0
    $imageCount = 0
    foreach ($e in $entries) {
        if ($null -ne $e.events) {
            $eventCount += @($e.events).Count
        }
        if ($null -ne $e.images) {
            $imageCount += @($e.images).Count
        }
    }
    return [pscustomobject]@{
        UpdatedAt  = [string]$Data.updatedAt
        EraCount   = $eras.Count
        EntryCount = $entries.Count
        EventCount = $eventCount
        ImageCount = $imageCount
    }
}

function Normalize-LineEndings {
    param([string]$Text)
    if ($null -eq $Text) { return '' }
    return ((Strip-Utf8Bom $Text) -replace "`r`n", "`n").TrimEnd("`r", "`n")
}

function Download-UrlBytes {
    param([Parameter(Mandatory = $true)][string]$Url)
    Ensure-Tls12
    $wc = New-Object System.Net.WebClient
    $wc.Headers.Add('User-Agent', 'YzwHistorySync/1.0')
    $wc.Headers.Add('Cache-Control', 'no-cache')
    try {
        return $wc.DownloadData($Url)
    } finally {
        $wc.Dispose()
    }
}

function Show-DiffSummary {
    param(
        [Parameter(Mandatory = $true)]$LocalData,
        [Parameter(Mandatory = $true)]$RemoteData
    )
    $localById = @{}
    foreach ($e in @($LocalData.entries)) {
        $localById[[string]$e.id] = $e
    }
    $remoteById = @{}
    foreach ($e in @($RemoteData.entries)) {
        $remoteById[[string]$e.id] = $e
    }

    $added = @()
    $removed = @()
    $changed = @()

    foreach ($e in @($RemoteData.entries)) {
        $key = [string]$e.id
        if (-not $localById.ContainsKey($key)) {
            $added += $e
        } else {
            $rJson = $e | ConvertTo-Json -Depth 10 -Compress
            $lJson = $localById[$key] | ConvertTo-Json -Depth 10 -Compress
            if ($rJson -ne $lJson) {
                $changed += $e
            }
        }
    }
    foreach ($e in @($LocalData.entries)) {
        $key = [string]$e.id
        if (-not $remoteById.ContainsKey($key)) {
            $removed += $e
        }
    }

    Write-Host "  差异概览: 远端新增 $($added.Count) 条 / 仅本地有 $($removed.Count) 条 / 内容变动 $($changed.Count) 条" -ForegroundColor Cyan
    foreach ($item in ($added | Select-Object -First 5)) {
        $preview = if ($item.events -and @($item.events).Count -gt 0) { [string]@($item.events)[0].text } else { '' }
        if ($preview.Length -gt 48) { $preview = $preview.Substring(0, 48) + '...' }
        Write-Host "    + [id=$($item.id) $($item.date)] $preview" -ForegroundColor Green
    }
    if ($added.Count -gt 5) {
        Write-Host "    ... 另有 $($added.Count - 5) 条新增" -ForegroundColor DarkGray
    }
    foreach ($item in ($changed | Select-Object -First 5)) {
        Write-Host "    ~ [id=$($item.id) $($item.date)] 节点内容有更新" -ForegroundColor Yellow
    }
    if ($changed.Count -gt 5) {
        Write-Host "    ... 另有 $($changed.Count - 5) 条内容变动" -ForegroundColor DarkGray
    }
    foreach ($item in ($removed | Select-Object -First 5)) {
        Write-Host "    - [id=$($item.id) $($item.date)] 仅存在于本地" -ForegroundColor DarkYellow
    }
    if ($removed.Count -gt 5) {
        Write-Host "    ... 另有 $($removed.Count - 5) 条仅本地存在" -ForegroundColor DarkGray
    }
}

Write-Host '==========================================' -ForegroundColor Cyan
Write-Host '  Yzw 历史编年史同步工具（服务器 -> 本地）' -ForegroundColor Cyan
Write-Host '==========================================' -ForegroundColor Cyan
Write-Host "工作目录: $repoRoot"
Write-Host ''

$hasGitRepo = Test-Path -LiteralPath (Join-Path $repoRoot '.git')
if (-not $Branch -and $hasGitRepo) {
    $branchRes = Invoke-GitCapture -ArgsList @('rev-parse', '--abbrev-ref', 'HEAD')
    if ($branchRes.ExitCode -eq 0 -and $branchRes.StdOut.Trim()) {
        $Branch = $branchRes.StdOut.Trim()
    }
}
if (-not $Branch) { $Branch = 'main' }

$remoteJsonText = $null
$remoteObj = $null
$resolvedFrom = ''
$usedGitSource = $false

# 1. 首选 GitHub 远端（origin/<branch>:data/mc-history.json）
if ($Source -ne 'http') {
    if (-not $hasGitRepo) {
        if ($Source -eq 'git') {
            Write-Host '错误：当前目录没有 .git 仓库，无法使用 -Source git。' -ForegroundColor Red
            exit 1
        }
        Write-Host '提示：当前目录未检测到 .git，将改用 HTTPS 拉取。' -ForegroundColor Yellow
    } else {
        Write-Host "正在从 GitHub 拉取 origin/$Branch 最新记录..." -ForegroundColor Cyan
        $fetchCode = Invoke-GitConsole -ArgsList @('fetch', 'origin', $Branch)
        if ($fetchCode -eq 0) {
            $showRes = Invoke-GitCapture -ArgsList @('show', "origin/${Branch}:$historyRelPath")
            if ($showRes.ExitCode -eq 0 -and $showRes.StdOut.Trim()) {
                try {
                    $parsed = Parse-HistoryJson -JsonText $showRes.StdOut -OriginLabel "origin/${Branch}:$historyRelPath"
                    $remoteJsonText = $parsed.Text
                    $remoteObj = $parsed.Data
                    $resolvedFrom = "Git 远端 origin/$Branch"
                    $usedGitSource = $true

                    $logRes = Invoke-GitCapture -ArgsList @('log', '-1', '--format=%h %ci %s', "origin/$Branch", '--', $historyRelPath)
                    if ($logRes.ExitCode -eq 0 -and $logRes.StdOut.Trim()) {
                        Write-Host "远端最新提交: $($logRes.StdOut.Trim())" -ForegroundColor DarkGray
                    }
                } catch {
                    Write-Host "警告：解析 Git 远端 JSON 失败：$($_.Exception.Message)" -ForegroundColor Yellow
                }
            } else {
                Write-Host "警告：未能从 origin/${Branch}:$historyRelPath 读取内容。" -ForegroundColor Yellow
            }
        } else {
            Write-Host "警告：git fetch origin $Branch 失败（退出码 $fetchCode）。" -ForegroundColor Yellow
        }

        if (-not $remoteObj -and $Source -eq 'git') {
            Write-Host '错误：Git 源拉取失败，已停止（未回退 HTTP）。' -ForegroundColor Red
            exit 1
        }
        if (-not $remoteObj) {
            Write-Host '正在自动回退到 HTTPS 站内镜像源...' -ForegroundColor Yellow
        }
    }
}

# 2. HTTPS 兜底（依次尝试 raw.githubusercontent / ojolm.icu / github.io）
if (-not $remoteObj) {
    $ts = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    foreach ($baseUrl in $remoteUrls) {
        $probeUrl = "${baseUrl}?t=$ts"
        Write-Host "正在尝试拉取: $baseUrl" -ForegroundColor Cyan
        try {
            $bytes = Download-UrlBytes -Url $probeUrl
            $text = [System.Text.Encoding]::UTF8.GetString($bytes)
            $parsed = Parse-HistoryJson -JsonText $text -OriginLabel $baseUrl
            $remoteJsonText = $parsed.Text
            $remoteObj = $parsed.Data
            $resolvedFrom = "HTTPS ($baseUrl)"
            break
        } catch {
            Write-Host "  拉取失败：$($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
}

if (-not $remoteObj) {
    Write-Host '错误：所有远端数据源均拉取失败，未修改本地文件。' -ForegroundColor Red
    exit 1
}

Write-Host ''
Write-Host "已获取服务器最新数据（来源: $resolvedFrom）" -ForegroundColor Green
$remoteStats = Get-HistoryStats -Data $remoteObj
Write-Host "  服务器版: updatedAt=$($remoteStats.UpdatedAt) | 时期 $($remoteStats.EraCount) | 节点 $($remoteStats.EntryCount) | 事件 $($remoteStats.EventCount) | 图片 $($remoteStats.ImageCount)"

# 3. 对比本地 data/mc-history.json 与未提交改动保护
$localExists = Test-Path -LiteralPath $historyFullPath
$localJsonText = ''
$localObj = $null
$needWriteJson = $true

if ($localExists) {
    $localJsonText = [System.IO.File]::ReadAllText($historyFullPath, [System.Text.Encoding]::UTF8)
    try {
        $localParsed = Parse-HistoryJson -JsonText $localJsonText -OriginLabel '本地 data/mc-history.json'
        $localObj = $localParsed.Data
        $localStats = Get-HistoryStats -Data $localObj
        Write-Host "  本地当前: updatedAt=$($localStats.UpdatedAt) | 时期 $($localStats.EraCount) | 节点 $($localStats.EntryCount) | 事件 $($localStats.EventCount) | 图片 $($localStats.ImageCount)"
    } catch {
        Write-Host "  本地当前: 无法解析现有 JSON（$($_.Exception.Message)）" -ForegroundColor Yellow
    }

    if ((Normalize-LineEndings $localJsonText) -eq (Normalize-LineEndings $remoteJsonText)) {
        Write-Host ''
        Write-Host '本地 data/mc-history.json 已与服务器完全一致，无需重写 JSON。' -ForegroundColor Green
        $needWriteJson = $false
    } elseif ($null -ne $localObj) {
        Show-DiffSummary -LocalData $localObj -RemoteData $remoteObj
    }
} else {
    Write-Host '  本地当前: 尚不存在 data/mc-history.json，将新建写入。' -ForegroundColor Yellow
}

if ($needWriteJson) {
    $hasLocalDirty = $false
    if ($hasGitRepo -and $localExists) {
        $stRes = Invoke-GitCapture -ArgsList @('status', '--porcelain', '--', $historyRelPath)
        if ($stRes.ExitCode -eq 0 -and $stRes.StdOut.Trim() -ne '') {
            $hasLocalDirty = $true
        }
    }

    if ($hasLocalDirty) {
        Write-Host ''
        Write-Host '警告：检测到本地 data/mc-history.json 存在尚未提交的改动！' -ForegroundColor Yellow
        if ($DryRun) {
            Write-Host '[DryRun] 正式运行时将提示确认是否备份到系统临时目录并覆盖。' -ForegroundColor DarkGray
        } elseif (-not $Force) {
            $confirm = Read-Host '覆盖本地将先把当前文件备份到系统临时目录 (%TEMP%)。是否继续？[Y=备份并覆盖 / N=取消(默认)]'
            $ans = if ($confirm) { $confirm.Trim().ToUpperInvariant() } else { 'N' }
            if ($ans -ne 'Y') {
                Write-Host '已取消同步，本地文件保持不变。' -ForegroundColor Yellow
                exit 0
            }
        }
    }

    if ($DryRun) {
        Write-Host "[DryRun] 将更新写入 $historyRelPath" -ForegroundColor DarkGray
    } else {
        if ($hasLocalDirty -and $localExists) {
            $backupDir = Join-Path $env:TEMP 'yzw-history-backups'
            if (-not (Test-Path -LiteralPath $backupDir)) {
                [void](New-Item -ItemType Directory -Path $backupDir -Force)
            }
            $backupPath = Join-Path $backupDir ("mc-history-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
            Copy-Item -LiteralPath $historyFullPath -Destination $backupPath -Force
            Write-Host "已将本地改动备份至: $backupPath" -ForegroundColor DarkGray
        }
        $parentDir = Split-Path -Parent $historyFullPath
        if (-not (Test-Path -LiteralPath $parentDir)) {
            [void](New-Item -ItemType Directory -Path $parentDir -Force)
        }
        [System.IO.File]::WriteAllText($historyFullPath, $remoteJsonText, $utf8NoBom)
        Write-Host "已同步写入 $historyRelPath（UTF-8 无 BOM）。" -ForegroundColor Green
    }
}

# 4. 补齐本地缺失的史料图片
if (-not $SkipImages) {
    $missingImages = New-Object System.Collections.Generic.List[string]
    $seenImages = @{}
    foreach ($entry in @($remoteObj.entries)) {
        foreach ($img in @($entry.images)) {
            if ($null -eq $img -or -not $img.src) { continue }
            $src = ([string]$img.src).Trim().Replace('\', '/') -replace '^/+', ''
            if (-not $src -or $src -match '^https?://' -or $src.Contains('..')) { continue }
            if ($seenImages.ContainsKey($src)) { continue }
            $seenImages[$src] = $true
            $targetImgPath = Join-Path $repoRoot ($src -replace '/', '\')
            if (-not (Test-Path -LiteralPath $targetImgPath)) {
                $missingImages.Add($src)
            }
        }
    }

    Write-Host ''
    if ($missingImages.Count -eq 0) {
        Write-Host '所有史料图本地均已齐全，无需补下载。' -ForegroundColor DarkGray
    } else {
        Write-Host "发现 $($missingImages.Count) 张本地缺失的史料图：" -ForegroundColor Cyan
        foreach ($imgRel in $missingImages) {
            $targetImgPath = Join-Path $repoRoot ($imgRel -replace '/', '\')
            if ($DryRun) {
                Write-Host "  [DryRun] 将补齐 $imgRel" -ForegroundColor DarkGray
                continue
            }

            $imgBytes = $null
            if ($usedGitSource) {
                $gitImg = Invoke-GitCapture -ArgsList @('show', "origin/${Branch}:$imgRel") -Binary
                if ($gitImg.ExitCode -eq 0 -and $gitImg.Bytes.Length -gt 0) {
                    $imgBytes = $gitImg.Bytes
                }
            }
            if ($null -eq $imgBytes) {
                try {
                    $imgUrl = $rawAssetPrefix + $imgRel
                    $imgBytes = Download-UrlBytes -Url $imgUrl
                } catch {
                    Write-Host "  警告：下载 $imgRel 失败（$($_.Exception.Message)）" -ForegroundColor Yellow
                    continue
                }
            }

            if ($null -ne $imgBytes -and $imgBytes.Length -gt 0) {
                $imgDir = Split-Path -Parent $targetImgPath
                if (-not (Test-Path -LiteralPath $imgDir)) {
                    [void](New-Item -ItemType Directory -Path $imgDir -Force)
                }
                [System.IO.File]::WriteAllBytes($targetImgPath, $imgBytes)
                Write-Host "  已补齐: $imgRel ($($imgBytes.Length) bytes)" -ForegroundColor Green
            }
        }
    }
}

# 5. 可选：同步 history.html 内联 ERAS / HISTORY_ENTRIES 兜底数据
if ($SyncHtml) {
    Write-Host ''
    if (-not (Test-Path -LiteralPath $historyHtmlFullPath)) {
        Write-Host '警告：未找到 history.html，跳过内联同步。' -ForegroundColor Yellow
    } else {
        $htmlText = [System.IO.File]::ReadAllText($historyHtmlFullPath, [System.Text.Encoding]::UTF8)
        $markerStart = '        let ERAS = ['
        $markerEnd = '// ==================== 远端数据同步与工具函数 ===================='
        $idxStart = $htmlText.IndexOf($markerStart)
        $idxEnd = $htmlText.IndexOf($markerEnd)
        if ($idxStart -lt 0 -or $idxEnd -le $idxStart) {
            Write-Host '警告：history.html 中未匹配到内联 ERAS / HISTORY_ENTRIES 区块，跳过同步。' -ForegroundColor Yellow
        } else {
            $newline = if ($htmlText.Contains("`r`n")) { "`r`n" } else { "`n" }
            $erasBlock = ''
            $entriesBlock = ''

            $nodeCmd = Get-Command node -ErrorAction SilentlyContinue
            if ($null -ne $nodeCmd) {
                $tmpJson = [System.IO.Path]::GetTempFileName()
                try {
                    [System.IO.File]::WriteAllText($tmpJson, $remoteJsonText, $utf8NoBom)
                    $nodeCode = "const fs=require('fs');const d=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));process.stdout.write(JSON.stringify(d.eras,null,10)+'\n___SPLIT___\n'+JSON.stringify(d.entries,null,10));"
                    $psiNode = New-Object System.Diagnostics.ProcessStartInfo
                    $psiNode.FileName = $nodeCmd.Source
                    $psiNode.Arguments = "-e `"$nodeCode`" `"$tmpJson`""
                    $psiNode.UseShellExecute = $false
                    $psiNode.RedirectStandardOutput = $true
                    $psiNode.RedirectStandardError = $true
                    $psiNode.CreateNoWindow = $true
                    $psiNode.StandardOutputEncoding = [System.Text.Encoding]::UTF8
                    $psiNode.StandardErrorEncoding = [System.Text.Encoding]::UTF8
                    $pNode = New-Object System.Diagnostics.Process
                    $pNode.StartInfo = $psiNode
                    [void]$pNode.Start()
                    $nodeOutTask = $pNode.StandardOutput.ReadToEndAsync()
                    $nodeErrTask = $pNode.StandardError.ReadToEndAsync()
                    $pNode.WaitForExit()
                    $nodeOut = $nodeOutTask.GetAwaiter().GetResult()
                    $nodeErr = $nodeErrTask.GetAwaiter().GetResult()
                    $nodeExit = $pNode.ExitCode
                    $pNode.Dispose()
                    if ($nodeExit -eq 0 -and $nodeOut.Contains('___SPLIT___')) {
                        $parts = $nodeOut -split '___SPLIT___', 2
                        $erasBlock = $parts[0].Trim()
                        $entriesBlock = $parts[1].Trim()
                    } else {
                        Write-Host "警告：Node 格式化失败（$nodeErr），改用 PowerShell 序列化。" -ForegroundColor Yellow
                    }
                } finally {
                    Remove-Item -LiteralPath $tmpJson -Force -ErrorAction SilentlyContinue
                }
            }

            if (-not $erasBlock -or -not $entriesBlock) {
                $erasBlock = ($remoteObj.eras | ConvertTo-Json -Depth 10).Trim()
                $entriesBlock = ($remoteObj.entries | ConvertTo-Json -Depth 10).Trim()
            }

            $replacement = "        let ERAS = $erasBlock;$newline$newline        let HISTORY_ENTRIES = $entriesBlock;$newline$newline        "
            $replacement = ($replacement -replace "`r?`n", $newline)
            $newHtml = $htmlText.Substring(0, $idxStart) + $replacement + $htmlText.Substring($idxEnd)

            if ((Normalize-LineEndings $newHtml) -eq (Normalize-LineEndings $htmlText)) {
                Write-Host 'history.html 内联 ERAS / HISTORY_ENTRIES 已与服务器一致，无需更新。' -ForegroundColor Green
            } elseif ($DryRun) {
                Write-Host '[DryRun] 将同步更新 history.html 中的内联 ERAS 与 HISTORY_ENTRIES。' -ForegroundColor DarkGray
            } else {
                [System.IO.File]::WriteAllText($historyHtmlFullPath, $newHtml, $utf8NoBom)
                Write-Host '已同步更新 history.html 内联 ERAS 与 HISTORY_ENTRIES。' -ForegroundColor Green
            }
        }
    }
}

Write-Host ''
if ($DryRun) {
    Write-Host '==========================================' -ForegroundColor Green
    Write-Host '  演练结束（DryRun）：未修改任何本地文件。' -ForegroundColor Green
    Write-Host '==========================================' -ForegroundColor Green
} else {
    Write-Host '==========================================' -ForegroundColor Green
    Write-Host '  历史编年史同步完成！' -ForegroundColor Green
    Write-Host '==========================================' -ForegroundColor Green
}
