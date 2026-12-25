# ============================================
# Weekly TXT -> HTML Generator
# 全週再生成・既存HTML上書き対応版
# ============================================

$ErrorActionPreference = "Stop"

# ============================================
# フォルダ設定
# ============================================

$historyFolder = "C:\Users\winserverroot\OneDrive\Historical"
$htmlFolder = "C:\Users\winserverroot\OneDrive\Historical\html"

if (-not (Test-Path $htmlFolder)) {
    New-Item -ItemType Directory -Path $htmlFolder -Force | Out-Null
}

# ============================================
# TXTファイル一覧
# ============================================

$files = @(
    Get-ChildItem -Path $historyFolder -Filter "weekly_*.txt" -File |
    Where-Object {
        $_.BaseName -match '^weekly_\d{8}_\d{8}$'
    } |
    Sort-Object Name
)

if ($files.Count -eq 0) {
    Write-Host "Weekly TXT files not found." -ForegroundColor Red
    exit 1
}

# ============================================
# 評価の背景色
# ============================================

function Get-ComfortColor {
    param([string]$level)

    switch -Wildcard ($level) {
        "*極寒*"             { return "#b3d9ff" }
        "*寒くてたまらない*" { return "#d0e7ff" }
        "*寒い*"             { return "#e3f2fd" }
        "*肌寒い*"           { return "#f0f8ff" }
        "*何も感じない*"     { return "#ffffff" }
        "*快適*"             { return "#e8ffe8" }
        "*不快感出始め*"     { return "#fff4e5" }
        "*半数が不快*"       { return "#ffe8cc" }
        "*全員不快*"         { return "#ffd6d6" }
        default              { return "#ffffff" }
    }
}

# ============================================
# HTML特殊文字エスケープ
# ============================================

function Escape-Html {
    param([string]$Value)

    return [System.Net.WebUtility]::HtmlEncode($Value)
}

# ============================================
# TXTデータ行の解析
# ============================================

function Parse-WeeklyRow {
    param(
        [string]$Line,
        [bool]$IsOverseas
    )

    if ([string]::IsNullOrWhiteSpace($Line)) {
        return $null
    }

    # 数値列を基準に分割する
    # 地名には空白が含まれていてもよい
    $number = '[+-]?\d+(?:\.\d+)?'

    if ($IsOverseas) {
        $pattern = "^\s*(.+?)\s+([A-Z]{2})\s+($number)\s+($number)\s+($number)\s+(.+?)\s*$"
    }
    else {
        $pattern = "^\s*(.+?)\s+($number)\s+($number)\s+($number)\s+(.+?)\s*$"
    }

    if ($Line -notmatch $pattern) {
        return $null
    }

    if ($IsOverseas) {
        return [PSCustomObject]@{
            City = $matches[1].Trim()
            Country = $matches[2].Trim()
            Temp = $matches[3].Trim()
            Hum = $matches[4].Trim()
            DI = $matches[5].Trim()
            Level = $matches[6].Trim()
        }
    }
    else {
        return [PSCustomObject]@{
            City = $matches[1].Trim()
            Country = ""
            Temp = $matches[2].Trim()
            Hum = $matches[3].Trim()
            DI = $matches[4].Trim()
            Level = $matches[5].Trim()
        }
    }
}

# ============================================
# HTML生成関数
# ============================================

function Convert-WeeklyTxtToHtml {
    param(
        [string]$TxtPath,
        [string]$HtmlPath,
        [string]$FromDateStr,
        [string]$ToDateStr
    )

    $lines = @(Get-Content -Path $TxtPath -Encoding UTF8)

    $section = ""
    $jpRows = @()
    $overseasRows = @()

    $jpSkipped = 0
    $overseasSkipped = 0

    foreach ($line in $lines) {

        if ($line.Contains("【国内（JP）】")) {
            $section = "JP"
            continue
        }

        if ($line.Contains("【海外（NOT JP）】")) {
            $section = "OVERSEAS"
            continue
        }

        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }

        # 見出し・区切り線を除外
        if ($line -match '^\s*[-=─]+\s*$') {
            continue
        }

        if ($line -match '^\s*地名\s+') {
            continue
        }

        if ($section -eq "JP") {

            $row = Parse-WeeklyRow -Line $line -IsOverseas $false

            if ($null -ne $row) {
                $jpRows += $row
            }
            else {
                $jpSkipped++
                Write-Warning "JP skipped: $line"
            }
        }
        elseif ($section -eq "OVERSEAS") {

            $row = Parse-WeeklyRow -Line $line -IsOverseas $true

            if ($null -ne $row) {
                $overseasRows += $row
            }
            else {
                $overseasSkipped++
                Write-Warning "Overseas skipped: $line"
            }
        }
    }

    # データ行がなければ既存HTMLを保護
    if ($jpRows.Count -eq 0 -and $overseasRows.Count -eq 0) {
        throw "No valid data rows: $TxtPath"
    }

    # ========================================
    # HTML本文
    # ========================================

    $html = @"
<!DOCTYPE html>
<html lang='ja'>
<head>
<meta charset='UTF-8'>
<title>Weekly $FromDateStr-$ToDateStr</title>
<style>
body { font-family:'Helvetica Neue',Arial,Meiryo;background:#f5f7fa;padding:30px; }
.container { max-width:1000px;margin:0 auto;background:#fff;padding:25px 40px;
             border-radius:8px;box-shadow:0 4px 15px rgba(0,0,0,0.05); }
h1 { font-size:24px;color:#2c3e50;border-bottom:2px solid #3498db;padding-bottom:10px; }
h2 { font-size:18px;color:#34495e;margin-top:30px;border-left:4px solid #3498db;padding-left:8px; }
table { width:100%;border-collapse:collapse;margin-bottom:20px;font-size:14px; }
th,td { padding:10px 12px;border-bottom:1px solid #e2e8f0; }
th { background:#f8fafc;color:#475569;font-weight:600; }
.num { text-align:right;font-variant-numeric:tabular-nums; }
</style>
</head>
<body>
<div class='container'>
<h1>Weekly 平均気温・湿度レポート（$FromDateStr〜$ToDateStr）</h1>
"@

    # ========================================
    # 国内
    # ========================================

    $html += "<h2>国内（JP）</h2><table><thead><tr>"
    $html += "<th>地名</th><th class='num'>AvgTemp</th><th class='num'>AvgHum</th><th class='num'>DI</th><th>評価</th>"
    $html += "</tr></thead><tbody>"

    foreach ($row in $jpRows) {

        $city = Escape-Html $row.City
        $temp = Escape-Html $row.Temp
        $hum = Escape-Html $row.Hum
        $di = Escape-Html $row.DI
        $level = Escape-Html $row.Level

        $bg = Get-ComfortColor $row.Level

        $html += "<tr style='background:$bg;'><td>$city</td><td class='num'>$temp</td><td class='num'>$hum</td><td class='num'>$di</td><td>$level</td></tr>"
    }

    $html += "</tbody></table>"

    # ========================================
    # 海外
    # ========================================

    $html += "<h2>海外（NOT JP）</h2><table><thead><tr>"
    $html += "<th>地名</th><th>国</th><th class='num'>AvgTemp</th><th class='num'>AvgHum</th><th class='num'>DI</th><th>評価</th>"
    $html += "</tr></thead><tbody>"

    foreach ($row in $overseasRows) {

        $city = Escape-Html $row.City
        $country = Escape-Html $row.Country
        $temp = Escape-Html $row.Temp
        $hum = Escape-Html $row.Hum
        $di = Escape-Html $row.DI
        $level = Escape-Html $row.Level

        $bg = Get-ComfortColor $row.Level

        $html += "<tr style='background:$bg;'><td>$city</td><td>$country</td><td class='num'>$temp</td><td class='num'>$hum</td><td class='num'>$di</td><td>$level</td></tr>"
    }

    $html += "</tbody></table></div></body></html>"

    # ========================================
    # HTML上書き保存
    # ========================================

    $html | Out-File -FilePath $HtmlPath -Encoding UTF8 -Force

    Write-Host "HTML generated: $HtmlPath" -ForegroundColor Green
    Write-Host "  JP records: $($jpRows.Count)"
    Write-Host "  Overseas records: $($overseasRows.Count)"
    Write-Host "  JP skipped: $jpSkipped"
    Write-Host "  Overseas skipped: $overseasSkipped"

    if ($html.Contains("オイミヤコン")) {
        Write-Host "  Oymyakon: FOUND" -ForegroundColor Green
    }
}

# ============================================
# 全週TXTを処理
# ============================================

$successCount = 0
$errorCount = 0

foreach ($file in $files) {

    try {

        if ($file.BaseName -notmatch '^weekly_(\d{8})_(\d{8})$') {
            continue
        }

        $fromDateStr = $matches[1]
        $toDateStr = $matches[2]

        $htmlPath = Join-Path $htmlFolder (
            "weekly_{0}_{1}.html" -f $fromDateStr, $toDateStr
        )

        Convert-WeeklyTxtToHtml `
            -TxtPath $file.FullName `
            -HtmlPath $htmlPath `
            -FromDateStr $fromDateStr `
            -ToDateStr $toDateStr

        $successCount++
    }
    catch {

        $errorCount++

        Write-Host "ERROR: $($file.Name)" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "========================================"
Write-Host "Weekly HTML generation completed."
Write-Host "Success: $successCount"
Write-Host "Errors : $errorCount"
Write-Host "========================================"

if ($errorCount -gt 0) {
    exit 1
}