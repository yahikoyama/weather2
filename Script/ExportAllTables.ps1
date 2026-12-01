# ExportAllTables_Reader.ps1

$ErrorActionPreference = "Stop"

# ==================================================
# 設定
# ==================================================

$configPath = "C:\weather\config\dbconfig.json"
$outputDir  = "C:\weather\CSV\DBExport"

# ==================================================
# 設定ファイル読込
# ==================================================

if (!(Test-Path $configPath))
{
    throw "設定ファイルが見つかりません: $configPath"
}

$config = Get-Content $configPath -Encoding UTF8 | ConvertFrom-Json

$server   = $config.Server
$database = $config.Database
$user     = $config.User
$password = $config.Password

# ==================================================
# 出力フォルダ作成
# ==================================================

New-Item `
    -ItemType Directory `
    -Path $outputDir `
    -Force | Out-Null

# ==================================================
# SQL接続
# ==================================================

$connectionString = @"
Server=$server;
Database=$database;
User ID=$user;
Password=$password;
TrustServerCertificate=True;
MultipleActiveResultSets=True;
"@

$connection = New-Object System.Data.SqlClient.SqlConnection($connectionString)

try
{
    $connection.Open()

    Write-Host ""
    Write-Host "========================================"
    Write-Host "Database Export Start"
    Write-Host "Database : $database"
    Write-Host "Output   : $outputDir"
    Write-Host "========================================"
    Write-Host ""

    # ==================================================
    # テーブル一覧取得
    # BK / bk を含むテーブルは除外
    # ==================================================

    $tableSql = @"
SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE='BASE TABLE'
  AND UPPER(TABLE_NAME) NOT LIKE '%BK%'
ORDER BY TABLE_NAME
"@

    $tableCmd = $connection.CreateCommand()
    $tableCmd.CommandText = $tableSql

    $tableReader = $tableCmd.ExecuteReader()

    $tables = @()

    while ($tableReader.Read())
    {
        $tables += [PSCustomObject]@{
            Schema = $tableReader["TABLE_SCHEMA"]
            Table  = $tableReader["TABLE_NAME"]
        }
    }

    $tableReader.Close()

    Write-Host "Table Count : $($tables.Count)"
    Write-Host ""

    # ==================================================
    # 各テーブルをCSV出力
    # ==================================================

    foreach ($tbl in $tables)
    {
        $schema = $tbl.Schema
        $table  = $tbl.Table

        Write-Host "Exporting : $table"

        $csvFile = Join-Path $outputDir "$table.csv"

        if (Test-Path $csvFile)
        {
            Remove-Item $csvFile -Force
        }

        $query = "SELECT * FROM [$schema].[$table]"

        $cmd = $connection.CreateCommand()
        $cmd.CommandText = $query
        $cmd.CommandTimeout = 0

        $reader = $cmd.ExecuteReader()

        $writer = New-Object System.IO.StreamWriter(
            $csvFile,
            $false,
            [System.Text.UTF8Encoding]::new($true)
        )

        try
        {
            # ------------------------------------------
            # ヘッダー出力
            # ------------------------------------------

            $columnNames = for ($i=0; $i -lt $reader.FieldCount; $i++)
            {
                '"' + $reader.GetName($i).Replace('"','""') + '"'
            }

            $writer.WriteLine(($columnNames -join ","))

            # ------------------------------------------
            # データ出力
            # ------------------------------------------

            $rowCount = 0

            while ($reader.Read())
            {
                $values = for ($i=0; $i -lt $reader.FieldCount; $i++)
                {
                    if ($reader.IsDBNull($i))
                    {
                        '""'
                    }
                    else
                    {
                        '"' + $reader.GetValue($i).ToString().Replace('"','""') + '"'
                    }
                }

                $writer.WriteLine(($values -join ","))

                $rowCount++

                if (($rowCount % 100000) -eq 0)
                {
                    Write-Host "  Rows : $rowCount"
                }
            }

            Write-Host "  Total Rows : $rowCount"
            Write-Host "  File       : $csvFile"
        }
        finally
        {
            $writer.Close()
            $reader.Close()
        }

        Write-Host ""
    }

    Write-Host ""
    Write-Host "========================================"
    Write-Host "Export Completed"
    Write-Host "========================================"
}
finally
{
    if ($connection.State -eq 'Open')
    {
        $connection.Close()
    }
}
