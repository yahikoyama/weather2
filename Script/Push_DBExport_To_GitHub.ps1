# Push_DBExport_To_GitHub.ps1

$ErrorActionPreference = "Stop"

# ==================================================
# 設定
# ==================================================

$SourceDir = "C:\weather\CSV\DBExport"

# weather2 リポジトリのローカルパス
$RepoDir   = "C:\Users\winserverroot\weather2"

$TargetDir = Join-Path $RepoDir "CSV\DBExport"

# ==================================================
# 確認
# ==================================================

if (!(Test-Path $SourceDir))
{
    throw "ソースフォルダが存在しません: $SourceDir"
}

if (!(Test-Path $RepoDir))
{
    throw "リポジトリが存在しません: $RepoDir"
}

# ==================================================
# フォルダ作成
# ==================================================

New-Item `
    -ItemType Directory `
    -Path $TargetDir `
    -Force | Out-Null

# ==================================================
# CSVコピー
# ==================================================

Write-Host ""
Write-Host "Copy CSV Files..."

Get-ChildItem `
    -Path $SourceDir `
    -Filter "*.csv" `
    -File |
ForEach-Object {

    $dest = Join-Path $TargetDir $_.Name

    Copy-Item `
        -Path $_.FullName `
        -Destination $dest `
        -Force

    Write-Host "Copied : $($_.Name)"
}

# ==================================================
# Git
# ==================================================

Set-Location $RepoDir

Write-Host ""
Write-Host "Git Add..."

git add CSV/DBExport/*.csv

if ($LASTEXITCODE -ne 0)
{
    throw "git add failed."
}

# ==================================================
# 変更確認
# ==================================================

$status = git status --porcelain

if ([string]::IsNullOrWhiteSpace($status))
{
    Write-Host ""
    Write-Host "No Changes."
    exit 0
}

# ==================================================
# Commit
# ==================================================

$CommitMessage =
    "Update DBExport CSV " +
    (Get-Date -Format "yyyy-MM-dd HH:mm:ss")

Write-Host ""
Write-Host "Git Commit..."

git commit -m $CommitMessage

if ($LASTEXITCODE -ne 0)
{
    throw "git commit failed."
}

# ==================================================
# Fetch
# ==================================================

Write-Host ""
Write-Host "Git Fetch..."

git fetch origin

if ($LASTEXITCODE -ne 0)
{
    throw "git fetch failed."
}

# ==================================================
# Pull Rebase
# ==================================================

Write-Host ""
Write-Host "Git Pull Rebase..."

git pull --rebase origin main

if ($LASTEXITCODE -ne 0)
{
    throw "git pull --rebase failed."
}


# ==================================================
# Push
# ==================================================

Write-Host ""
Write-Host "Git Push..."

git push origin main

if ($LASTEXITCODE -ne 0)
{
    throw "git push failed."
}

# ==================================================
# 完了
# ==================================================

Write-Host ""
Write-Host "========================================"
Write-Host "GitHub Upload Completed"
Write-Host "========================================"

git status