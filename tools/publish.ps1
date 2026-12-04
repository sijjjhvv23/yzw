param(
    [string]$Message = '',
    [switch]$KeepLocalJson,
    [switch]$DiscardLocalJson,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $repoRoot

$protectedJsonPaths = @('data/pubg-data.json', 'data/mc-news.json')

function Invoke-Git {
    param([Parameter(Mandatory = $true)][string[]]$ArgsList)
    & git @ArgsList
    if ($LASTEXITCODE -ne 0) {
        throw "git $($ArgsList -join ' ') 执行失败（退出码 $LASTEXITCODE）。"
    }
}

Write-Host '==========================================' -ForegroundColor Cyan
Write-Host '  Yzw 网站一键安全发布工具（保护线上 JSON）' -ForegroundColor Cyan
Write-Host '==========================================' -ForegroundColor Cyan
Write-Host "工作目录: $repoRoot"
Write-Host ''

if (-not (Test-Path -LiteralPath (Join-Path $repoRoot '.git'))) {
    Write-Host '错误：当前目录尚未初始化 Git 仓库。' -ForegroundColor Red
    exit 1
}

$branch = (& git rev-parse --abbrev-ref HEAD 2>$null).Trim()
if (-not $branch) { $branch = 'main' }

# 1. 检查本地是否改动了已跟踪的线上后台 JSON（pubg-data.json / mc-news.json），防止误覆盖线上数据
$modifiedTrackedJson = @()
foreach ($jsonPath in $protectedJsonPaths) {
    $trackedList = (& git ls-files -- $jsonPath)
    $isTracked = ($null -ne $trackedList -and ($trackedList | Out-String).Trim() -ne '')
    if ($isTracked) {
        $st = (& git status --porcelain -- $jsonPath)
        if ($st) {
            $modifiedTrackedJson += $jsonPath
        }
    }
}

if ($modifiedTrackedJson.Count -gt 0) {
    Write-Host '检测到以下已跟踪线上数据文件存在本地未提交改动：' -ForegroundColor Yellow
    foreach ($p in $modifiedTrackedJson) {
        Write-Host "  $p" -ForegroundColor Yellow
    }

    $choice = 'Y'
    if ($KeepLocalJson) {
        $choice = 'K'
    } elseif ($DiscardLocalJson) {
        $choice = 'Y'
    } else {
        $inputChoice = Read-Host '为保护 GitHub 上的最新后台数据，默认丢弃本地该 JSON 改动并同步线上版本。[Y=丢弃本地JSON继续(默认) / K=保留本地JSON一并提交 / N=取消]'
        if ($inputChoice) { $choice = $inputChoice.Trim().ToUpperInvariant() }
    }

    if ($choice -eq 'N') {
        Write-Host '已取消发布，未做任何更改。' -ForegroundColor Yellow
        exit 0
    } elseif ($choice -eq 'K') {
        Write-Host "将保留上述 JSON 修改参与本次提交。" -ForegroundColor Yellow
    } else {
        foreach ($p in $modifiedTrackedJson) {
            if ($DryRun) {
                Write-Host "[DryRun] 将还原本地 $p 到 HEAD" -ForegroundColor DarkGray
            } else {
                & git reset HEAD -- $p *> $null
                Invoke-Git @('checkout', 'HEAD', '--', $p)
                Write-Host "已还原本地 $p，确保不会覆盖线上数据。" -ForegroundColor Green
            }
        }
    }
    Write-Host ''
}

# 2. 检查其余网页/资源文件改动
$statusLines = @(& git status --porcelain | Where-Object { $_ -and $_.Trim() -ne '' })

if ($statusLines.Count -gt 0) {
    Write-Host '本次待发布的本地改动：' -ForegroundColor Cyan
    foreach ($line in $statusLines) {
        Write-Host "  $line"
    }
    Write-Host ''

    # 若改动涉及新闻页面或新闻编辑器，自动执行兼容性检查
    $touchedNews = $statusLines | Where-Object { $_ -match 'news\.html|news-detail\.html|news-editor\.html' }
    if ($touchedNews -and (Test-Path -LiteralPath 'tools/test-news-editor.cjs')) {
        if (Get-Command node -ErrorAction SilentlyContinue) {
            Write-Host '检测到新闻相关文件改动，正在运行兼容性检查...' -ForegroundColor Cyan
            & node tools/test-news-editor.cjs
            if ($LASTEXITCODE -ne 0) {
                Write-Host '新闻编辑器兼容性检查未通过，已中止发布。' -ForegroundColor Red
                exit 1
            }
            Write-Host ''
        }
    }

    if (-not $Message) {
        $defaultMsg = 'Update website ' + (Get-Date -Format 'yyyy-MM-dd HH:mm')
        if ($DryRun) {
            $Message = $defaultMsg
        } else {
            $userMsg = Read-Host "请输入提交说明（直接回车默认: $defaultMsg）"
            $Message = if ($userMsg -and $userMsg.Trim() -ne '') { $userMsg.Trim() } else { $defaultMsg }
        }
    }

    if ($DryRun) {
        Write-Host "[DryRun] git add -A && git commit -m `"$Message`"" -ForegroundColor DarkGray
    } else {
        Invoke-Git @('add', '-A')
        Invoke-Git @('commit', '-m', $Message)
        Write-Host "已完成本地提交: $Message" -ForegroundColor Green
        Write-Host ''
    }
} else {
    Write-Host '本地没有新的文件修改，将继续同步线上最新 JSON 数据并检查待推送提交。' -ForegroundColor DarkGray
    Write-Host ''
}

if ($DryRun) {
    Write-Host "[DryRun] git pull --rebase origin $branch" -ForegroundColor DarkGray
    Write-Host "[DryRun] git push origin $branch" -ForegroundColor DarkGray
    Write-Host '[DryRun] 演练完成，未实际修改或推送。' -ForegroundColor Green
    exit 0
}

# 3. 拉取 GitHub 最新提交（包含后台在线修改的 JSON 数据）并将本地网页提交变基到其后
Write-Host "正在同步 GitHub 远端最新记录 (origin/$branch)..." -ForegroundColor Cyan
& git pull --rebase origin $branch
if ($LASTEXITCODE -ne 0) {
    Write-Host ''
    Write-Host '拉取合并时发生冲突，正在自动回滚变基以保持仓库干净...' -ForegroundColor Red
    & git rebase --abort *> $null
    Write-Host '已安全中止变基。请检查是否有同一文件在网页端和本地被同时修改。' -ForegroundColor Yellow
    exit 1
}

# 4. 安全推送到 GitHub（绝不使用 --force）
Write-Host "正在推送到 GitHub (origin/$branch)..." -ForegroundColor Cyan
Invoke-Git @('push', 'origin', $branch)

Write-Host ''
Write-Host '==========================================' -ForegroundColor Green
Write-Host '  发布成功！线上 JSON 数据已安全保留并同步到本地。' -ForegroundColor Green
Write-Host '  GitHub Pages 预计约 1 分钟内完成刷新：' -ForegroundColor Green
Write-Host '  https://sijjjhvv23.github.io/yzw/' -ForegroundColor Green
Write-Host '==========================================' -ForegroundColor Green