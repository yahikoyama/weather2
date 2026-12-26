# weather2 Monthly Ranking Export
# Run on the 7th of each month; reads prior calendar month.
# Read-only SQL: WeatherLog and CityMaster.
$ErrorActionPreference = 'Stop'
$configPath = 'C:\weather\config\dbconfig.json'
$csvDir = 'C:\weather\CSV\Ranking'
$jpDir = 'C:\Users\winserverroot\OneDrive\Historical\Monthly'
$enDir = 'C:\Users\winserverroot\OneDrive\Historical_en\Monthly'

function Escape-Html([string]$text) {
    return [System.Net.WebUtility]::HtmlEncode($text)
}
function Get-Text([object]$value) {
    if ($null -eq $value -or $value -is [DBNull]) { return '' }
    return [string]$value
}
function Write-Utf8([string]$path, [string]$text) {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($path, $text, $utf8)
}
function Make-Table([object[]]$rows, [string]$lang) {
    if ($lang -eq 'ja') {
        $headers = @('順位','地点','国','平均気温 (℃)','平均湿度 (%)','DI')
    } else {
        $headers = @('Rank','Location','Country','Avg Temp (°C)','Avg Humidity (%)','DI')
    }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('<div class="scroll"><table><thead><tr>')
    foreach ($h in $headers) { [void]$sb.Append('<th>' + (Escape-Html $h) + '</th>') }
    [void]$sb.Append('</tr></thead><tbody>')
    foreach ($r in $rows) {
        $name = if ($lang -eq 'ja' -and -not [string]::IsNullOrWhiteSpace($r.CityJp)) { $r.CityJp } else { $r.CityEn }
        [void]$sb.Append('<tr>')
        foreach ($v in @($r.Rank,$name,$r.CountryCode,$r.AvgTemperature,$r.AvgHumidity,$r.DI)) {
            [void]$sb.Append('<td>' + (Escape-Html (Get-Text $v)) + '</td>')
        }
        [void]$sb.Append('</tr>')
    }
    [void]$sb.Append('</tbody></table></div>')
    return $sb.ToString()
}
function Make-Html([string]$lang, [string]$period, [string]$start, [string]$end, [object[]]$comfortable, [object[]]$hot, [object[]]$cold, [int]$count) {
    if ($lang -eq 'ja') {
        $title = '月間気象ランキング'; $a = '最も快適な地点 TOP10'; $b = '最も暑い地点 TOP10'; $c = '最も寒い地点 TOP10'
        $info = "対象期間：$start ～ $end　|　対象地点数：$count"
        $note = '注：快適度順位は暫定方式（DIが67.50に近い順）です。正式なweather2独自方式への差し替えが必要です。'
    } else {
        $title = 'Monthly Weather Ranking'; $a = 'Most Comfortable TOP 10'; $b = 'Hottest TOP 10'; $c = 'Coldest TOP 10'
        $info = "Period: $start to $end | Locations: $count"
        $note = 'Note: Comfort ranking is provisional (closest DI to 67.50), not the established weather2 custom ranking.'
    }
    $t1 = Make-Table $comfortable $lang
    $t2 = Make-Table $hot $lang
    $t3 = Make-Table $cold $lang
    return @"
<!DOCTYPE html>
<html lang="$lang"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>weather2 | $title $period</title>
<style>
body{font-family:Arial,Meiryo,sans-serif;background:#f5f7fa;color:#243447;margin:0;padding:24px}
.container{max-width:1050px;margin:auto;background:#fff;padding:28px;border-radius:10px;box-shadow:0 4px 16px #22334412}
h1{font-size:1.6rem;border-bottom:3px solid #3498db;padding-bottom:12px}h2{font-size:1.2rem;border-left:5px solid #3498db;padding-left:12px;margin-top:32px}
.info{color:#526277}.scroll{overflow-x:auto}table{border-collapse:collapse;width:100%;min-width:650px}th,td{padding:10px 12px;border-bottom:1px solid #e2e8f0;text-align:left}th{background:#f8fafc}tr:nth-child(even){background:#fbfdff}.note{background:#f8fafc;padding:12px;border-left:4px solid #94a3b8;margin-top:28px}
@media(max-width:640px){body{padding:0}.container{padding:16px;border-radius:0}}
</style></head><body><main class="container">
<h1>weather2 | $title $period</h1><p class="info">$info</p>
<h2>$a</h2>$t1
<h2>$b</h2>$t2
<h2>$c</h2>$t3
<p class="note">$note</p></main></body></html>
"@
}

$connection = $null
try {
    # DB configuration (existing weather2 convention)
    $configPath = "C:\Weather\Config\dbconfig.json"
    $config = Get-Content -Raw $configPath | ConvertFrom-Json
    $connectionString = "Server=$($config.Server);Database=$($config.Database);User ID=$($config.User);Password=$($config.Password);"
    $firstThisMonth = (Get-Date -Day 1).Date
    $firstPreviousMonth = $firstThisMonth.AddMonths(-1)
    $start = $firstPreviousMonth.ToString('yyyy-MM-dd')
    $end = $firstThisMonth.AddDays(-1).ToString('yyyy-MM-dd')
    $period = $firstPreviousMonth.ToString('yyyyMM')

    Add-Type -AssemblyName System.Data
    $connection = New-Object System.Data.SqlClient.SqlConnection($connectionString)
    $connection.Open()
    $cmd = $connection.CreateCommand()
    $cmd.CommandTimeout = 180
    $cmd.CommandText = @'
SELECT W.CityCode, C.CityEn, C.CityJp, C.CountryCode,
       CAST(ROUND(AVG(CAST(W.Temperature AS FLOAT)),2) AS DECIMAL(10,2)) AS AvgTemperature,
       CAST(ROUND(AVG(CAST(W.Humidity AS FLOAT)),2) AS DECIMAL(10,2)) AS AvgHumidity,
       CAST(ROUND(0.81*AVG(CAST(W.Temperature AS FLOAT))
           + 0.01*AVG(CAST(W.Humidity AS FLOAT))*(0.99*AVG(CAST(W.Temperature AS FLOAT))-14.3)+46.3,2) AS DECIMAL(10,2)) AS DI
FROM dbo.WeatherLog W
JOIN dbo.CityMaster C ON C.CityCode = W.CityCode
WHERE W.LogDate >= @StartDate AND W.LogDate < @EndExclusive
  AND W.Temperature IS NOT NULL AND W.Humidity IS NOT NULL
GROUP BY W.CityCode, C.CityEn, C.CityJp, C.CountryCode;
'@
    [void]$cmd.Parameters.Add('@StartDate',[System.Data.SqlDbType]::Date)
    [void]$cmd.Parameters.Add('@EndExclusive',[System.Data.SqlDbType]::Date)
    $cmd.Parameters['@StartDate'].Value = $firstPreviousMonth
    $cmd.Parameters['@EndExclusive'].Value = $firstThisMonth
    $adapter = New-Object System.Data.SqlClient.SqlDataAdapter($cmd)
    $dt = New-Object System.Data.DataTable
    [void]$adapter.Fill($dt)
    if ($dt.Rows.Count -eq 0) { throw "No monthly data for $period" }

    $all = @($dt.Rows | ForEach-Object {
        [pscustomobject]@{
            CityCode = Get-Text $_['CityCode']; CityEn = Get-Text $_['CityEn']; CityJp = Get-Text $_['CityJp']; CountryCode = Get-Text $_['CountryCode']
            AvgTemperature = [decimal]$_['AvgTemperature']; AvgHumidity = [decimal]$_['AvgHumidity']; DI = [decimal]$_['DI']
            ComfortDistance = [math]::Abs([double]$_['DI'] - 67.50)
        }
    })
    $comfort = @($all | Sort-Object ComfortDistance,CityCode | Select-Object -First 10)
    $hot = @($all | Sort-Object @{Expression='AvgTemperature';Descending=$true},CityCode | Select-Object -First 10)
    $cold = @($all | Sort-Object AvgTemperature,CityCode | Select-Object -First 10)
    foreach ($group in @($comfort,$hot,$cold)) {
        for ($i=0; $i -lt $group.Count; $i++) { $group[$i] | Add-Member -NotePropertyName Rank -NotePropertyValue ($i+1) -Force }
    }
    foreach ($dir in @($csvDir,$jpDir,$enDir)) {
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    }
    $csvRows = foreach ($entry in @(@('Comfortable',$comfort),@('Hottest',$hot),@('Coldest',$cold))) {
        foreach ($r in $entry[1]) {
            [pscustomobject]@{Month=$period;Category=$entry[0];Rank=$r.Rank;CityCode=$r.CityCode;CityEn=$r.CityEn;CityJp=$r.CityJp;CountryCode=$r.CountryCode;AvgTemperature=$r.AvgTemperature;AvgHumidity=$r.AvgHumidity;DI=$r.DI}
        }
    }
    $csvPath = Join-Path $csvDir "Monthly_Ranking_$period.csv"
    $csvRows | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8 -Force
    $jpPath = Join-Path $jpDir "monthly_ranking_$period.html"
    $enPath = Join-Path $enDir "monthly_ranking_$period.html"
    Write-Utf8 $jpPath (Make-Html 'ja' $period $start $end $comfort $hot $cold $all.Count)
    Write-Utf8 $enPath (Make-Html 'en' $period $start $end $comfort $hot $cold $all.Count)
    Write-Host "Monthly ranking generated: $period"
    Write-Host $csvPath
    Write-Host $jpPath
    Write-Host $enPath
}
catch {
    Write-Error "Monthly ranking export failed: $($_.Exception.Message)"
    exit 1
}
finally {
    if ($null -ne $connection) { $connection.Dispose() }
}
