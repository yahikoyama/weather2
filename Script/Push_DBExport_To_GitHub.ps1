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

# 変更確認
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

# ==================================================
# Push
# ==================================================

Write-Host ""
Write-Host "Git Push..."

git push origin main

Write-Host ""
Write-Host "========================================"
Write-Host "GitHub Upload Completed"
Write-Host "========================================"