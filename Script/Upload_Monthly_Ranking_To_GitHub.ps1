# weather2 monthly ranking uploader (separate from CSV/HTML generation)
# Uploads the previous calendar month's 3 existing files only.
# Does not change SQL Server or local files.
$ErrorActionPreference = 'Stop'

$syncPath = 'C:\weather\config\sync.json'
$repo = 'yahikoyama/weather2'
$branch = 'main'
$firstOfMonth = (Get-Date -Day 1).Date
$month = $firstOfMonth.AddMonths(-1).ToString('yyyyMM')

$items = @(
    [pscustomobject]@{
        Local = "C:\Users\winserverroot\OneDrive\Historical\Monthly\monthly_ranking_$month.html"
        Remote = "Historical/Monthly/monthly_ranking_$month.html"
    },
    [pscustomobject]@{
        Local = "C:\Users\winserverroot\OneDrive\Historical_en\Monthly\monthly_ranking_$month.html"
        Remote = "Historical_en/Monthly/monthly_ranking_$month.html"
    },
    [pscustomobject]@{
        Local = "C:\weather\CSV\Ranking\Monthly_Ranking_$month.csv"
        Remote = "CSV/Ranking/Monthly_Ranking_$month.csv"
    }
)

function Get-HttpStatusCode($errorRecord) {
    try {
        if ($null -ne $errorRecord.Exception.Response) {
            return [int]$errorRecord.Exception.Response.StatusCode
        }
    } catch {}
    return -1
}

function Upload-File {
    param(
        [string]$LocalPath,
        [string]$RemotePath,
        [hashtable]$Headers
    )
    $url = "https://api.github.com/repos/$repo/contents/$RemotePath"
    $sha = $null
    try {
        $existing = Invoke-RestMethod -Uri $url -Method Get -Headers $Headers -ErrorAction Stop
        if ($existing.type -ne 'file') { throw "Remote path is not a file: $RemotePath" }
        $sha = [string]$existing.sha
    }
    catch {
        $status = Get-HttpStatusCode $_
        if ($status -ne 404) { throw }
    }

    # Preserve exact file bytes, including UTF-8 BOM if present.
    $rawBytes = [System.IO.File]::ReadAllBytes($LocalPath)
    $body = @{
        message = "Update monthly ranking $month : $RemotePath"
        content = [Convert]::ToBase64String($rawBytes)
        branch = $branch
    }
    if ($sha) { $body.sha = $sha }
    $json = $body | ConvertTo-Json -Depth 5 -Compress
    $response = Invoke-RestMethod -Uri $url -Method Put -Headers $Headers -Body $json -ContentType 'application/json; charset=utf-8' -ErrorAction Stop
    if (-not $response.content.sha) { throw "Upload response did not contain SHA: $RemotePath" }
    Write-Host "Uploaded: $RemotePath" -ForegroundColor Green
}

try {
    # Check all inputs before uploading anything.
    foreach ($item in $items) {
        if (-not (Test-Path -LiteralPath $item.Local -PathType Leaf)) {
            throw "Local file not found: $($item.Local)"
        }
    }
    if (-not (Test-Path -LiteralPath $syncPath -PathType Leaf)) {
        throw "Config file not found: $syncPath"
    }
    $sync = Get-Content -LiteralPath $syncPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $token = [string]$sync.token
    if ([string]::IsNullOrWhiteSpace($token)) { throw 'sync.json token is empty.' }

    $headers = @{
        Authorization = "Bearer $token"
        Accept = 'application/vnd.github+json'
        'User-Agent' = 'weather2-monthly-ranking-uploader'
        'X-GitHub-Api-Version' = '2022-11-28'
    }
    # Windows PowerShell 5.1 on Windows Server may require TLS 1.2.
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Write-Host "Uploading month: $month"
    foreach ($item in $items) {
        Upload-File -LocalPath $item.Local -RemotePath $item.Remote -Headers $headers
    }
    Write-Host 'All 3 monthly ranking files uploaded successfully.' -ForegroundColor Green
}
catch {
    Write-Host "Upload failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
