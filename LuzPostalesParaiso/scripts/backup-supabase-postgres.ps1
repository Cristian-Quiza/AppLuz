param(
  [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
  [string]$BackupRoot = 'C:\SoftwareProyects\Personales\AppLuz\BackUpSupabase',
  [string]$RestoreDatabase = 'portales_paraiso_restore_check',
  [int]$RetentionMonths = 24,
  [switch]$SkipRestoreValidation
)

$ErrorActionPreference = 'Stop'

$CriticalTables = @(
  'usuarios',
  'manzanas',
  'viviendas',
  'tarifas',
  'lecturas',
  'facturas',
  'facturacion_mensual',
  'pagos',
  'configuraciones'
)

function Write-Step([string]$Message) {
  Write-Host "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $Message"
}

function Read-EnvFile([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    throw "No existe $Path. Crea backend/.env con DATABASE_URL de Supabase."
  }

  $values = @{}
  Get-Content -LiteralPath $Path | ForEach-Object {
    $line = $_.Trim()
    if (-not $line -or $line.StartsWith('#')) { return }

    $separator = $line.IndexOf('=')
    if ($separator -lt 1) { return }

    $key = $line.Substring(0, $separator).Trim()
    $value = $line.Substring($separator + 1).Trim().Trim('"').Trim("'")
    $values[$key] = $value
  }
  return $values
}

function Resolve-PostgresTool([string]$Name) {
  $cmd = Get-Command $Name -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }

  $candidates = @()
  $roots = @(
    "$env:ProgramFiles\PostgreSQL",
    "${env:ProgramFiles(x86)}\PostgreSQL"
  ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

  foreach ($root in $roots) {
    $candidates += Get-ChildItem -LiteralPath $root -Recurse -Filter "$Name.exe" -ErrorAction SilentlyContinue |
      Select-Object -ExpandProperty FullName
  }

  $tool = $candidates |
    Sort-Object @{ Expression = { if ($_ -match '\\bin\\') { 0 } else { 1 } } }, @{ Expression = { $_ }; Descending = $true } |
    Select-Object -First 1
  if ($tool) { return $tool }

  throw "No se encontro $Name. Instala PostgreSQL Client Tools y asegúrate de tener pg_dump, pg_restore y psql en PATH."
}

function ConvertTo-ArgumentString([string[]]$Arguments) {
  return ($Arguments | ForEach-Object {
    if ($_ -match '[\s"]') {
      '"' + ($_.Replace('"', '\"')) + '"'
    } else {
      $_
    }
  }) -join ' '
}

function Redact-SecretText([string]$Value) {
  if (-not $Value) { return $Value }
  return ($Value -replace '(postgresql://[^:/@\s]+):([^@\s]+)@', '$1:***@')
}

function Invoke-LoggedCommand {
  param(
    [Parameter(Mandatory=$true)][string]$FilePath,
    [Parameter(Mandatory=$true)][string[]]$Arguments,
    [Parameter(Mandatory=$true)][string]$LogPath
  )

  $stdoutPath = Join-Path $env:TEMP ("portales-backup-stdout-{0}.log" -f ([guid]::NewGuid()))
  $stderrPath = Join-Path $env:TEMP ("portales-backup-stderr-{0}.log" -f ([guid]::NewGuid()))

  $process = Start-Process -FilePath $FilePath `
    -ArgumentList (ConvertTo-ArgumentString $Arguments) `
    -NoNewWindow `
    -Wait `
    -PassThru `
    -RedirectStandardOutput $stdoutPath `
    -RedirectStandardError $stderrPath

  $stdout = if (Test-Path -LiteralPath $stdoutPath) { Get-Content -LiteralPath $stdoutPath -Raw } else { '' }
  $stderr = if (Test-Path -LiteralPath $stderrPath) { Get-Content -LiteralPath $stderrPath -Raw } else { '' }
  Remove-Item -LiteralPath $stdoutPath, $stderrPath -Force -ErrorAction SilentlyContinue

  $combined = @($stdout, $stderr) | Where-Object { $_ }
  foreach ($item in $combined) {
    Add-Content -LiteralPath $LogPath -Value $item -Encoding utf8
    Write-Host $item
  }

  if ($process.ExitCode -ne 0) {
    $safeCommand = Redact-SecretText "$FilePath $($Arguments -join ' ')"
    throw "Comando falló con código $($process.ExitCode): $safeCommand"
  }

  return $stdout
}

function Invoke-ScalarQuery {
  param(
    [Parameter(Mandatory=$true)][string]$Psql,
    [Parameter(Mandatory=$true)][string]$DatabaseUrl,
    [Parameter(Mandatory=$true)][string]$Sql,
    [Parameter(Mandatory=$true)][string]$LogPath
  )

  $output = Invoke-LoggedCommand -FilePath $Psql -Arguments @(
    $DatabaseUrl,
    '-X',
    '-v', 'ON_ERROR_STOP=1',
    '-t',
    '-A',
    '-c', $Sql
  ) -LogPath $LogPath

  return ($output -split "\r?\n" | Where-Object { $_ -and $_.Trim() } | Select-Object -Last 1).Trim()
}

function Get-DatabaseUrlForDb([string]$DatabaseUrl, [string]$DatabaseName) {
  $builder = [System.UriBuilder]::new($DatabaseUrl)
  $builder.Path = "/$DatabaseName"
  return $builder.Uri.AbsoluteUri
}

New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null

$stamp = Get-Date -Format 'yyyy-MM'
$dumpPath = Join-Path $BackupRoot "portales_$stamp.dump"
$schemaPath = Join-Path $BackupRoot "portales_$stamp.schema.sql"
$countsPath = Join-Path $BackupRoot "portales_$stamp.counts.json"
$logPath = Join-Path $BackupRoot "portales_$stamp.backup.log"
$tmpDumpPath = "$dumpPath.tmp"
$tmpSchemaPath = "$schemaPath.tmp"
$tmpCountsPath = "$countsPath.tmp"

"=== Backup iniciado $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===" | Out-File -FilePath $logPath -Append -Encoding utf8

$envFile = Join-Path $ProjectRoot 'backend\.env'
$envValues = Read-EnvFile $envFile
$databaseUrl = $envValues['DATABASE_URL']

if (-not $databaseUrl -or -not $databaseUrl.StartsWith('postgresql://')) {
  throw "DATABASE_URL debe existir en backend/.env e iniciar con postgresql://"
}

$pgDump = Resolve-PostgresTool 'pg_dump'
$pgRestore = Resolve-PostgresTool 'pg_restore'
$psql = Resolve-PostgresTool 'psql'

Write-Step "Creando dump custom desde Supabase/PostgreSQL..."
Invoke-LoggedCommand -FilePath $pgDump -Arguments @(
  "--dbname=$databaseUrl",
  '--format=custom',
  '--verbose',
  '--no-owner',
  '--no-acl',
  '--schema=public',
  "--file=$tmpDumpPath"
) -LogPath $logPath

Write-Step "Creando export de esquema SQL..."
Invoke-LoggedCommand -FilePath $pgDump -Arguments @(
  "--dbname=$databaseUrl",
  '--schema-only',
  '--no-owner',
  '--no-acl',
  '--schema=public',
  "--file=$tmpSchemaPath"
) -LogPath $logPath

Write-Step "Tomando conteos de tablas críticas en origen..."
$sourceCounts = [ordered]@{}
foreach ($table in $CriticalTables) {
  $exists = Invoke-ScalarQuery -Psql $psql -DatabaseUrl $databaseUrl -Sql "select to_regclass('public.$table') is not null;" -LogPath $logPath
  if ($exists -eq 't' -or $exists -eq 'true') {
    $sourceCounts[$table] = [int](Invoke-ScalarQuery -Psql $psql -DatabaseUrl $databaseUrl -Sql "select count(*) from public.$table;" -LogPath $logPath)
  } else {
    $sourceCounts[$table] = $null
  }
}

$validation = [ordered]@{
  generated_at = (Get-Date).ToString('o')
  source = 'supabase_postgres'
  backup_file = $dumpPath
  restore_validation = if ($SkipRestoreValidation) { 'skipped' } else { 'pending' }
  source_counts = $sourceCounts
}

Move-Item -Force -LiteralPath $tmpDumpPath -Destination $dumpPath
Move-Item -Force -LiteralPath $tmpSchemaPath -Destination $schemaPath

if (-not $SkipRestoreValidation) {
  try {
    $maintenanceUrl = $env:LOCAL_POSTGRES_MAINTENANCE_URL
    if (-not $maintenanceUrl) {
      $localBackupEnv = Join-Path $BackupRoot 'backup.local.env'
      if (Test-Path -LiteralPath $localBackupEnv) {
        $localValues = Read-EnvFile $localBackupEnv
        $maintenanceUrl = $localValues['LOCAL_POSTGRES_MAINTENANCE_URL']
      }
    }
    if (-not $maintenanceUrl) {
      $maintenanceUrl = 'postgresql://postgres:postgres@127.0.0.1:5432/postgres'
    }

    $restoreUrl = Get-DatabaseUrlForDb $maintenanceUrl $RestoreDatabase

    Write-Step "Recreando base local de validación $RestoreDatabase..."
    Invoke-LoggedCommand -FilePath $psql -Arguments @(
      $maintenanceUrl,
      '-X',
      '-v', 'ON_ERROR_STOP=1',
      '-c', "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '$RestoreDatabase';"
    ) -LogPath $logPath
    Invoke-LoggedCommand -FilePath $psql -Arguments @(
      $maintenanceUrl,
      '-X',
      '-v', 'ON_ERROR_STOP=1',
      '-c', "DROP DATABASE IF EXISTS $RestoreDatabase;"
    ) -LogPath $logPath
    Invoke-LoggedCommand -FilePath $psql -Arguments @(
      $maintenanceUrl,
      '-X',
      '-v', 'ON_ERROR_STOP=1',
      '-c', "CREATE DATABASE $RestoreDatabase;"
    ) -LogPath $logPath

    Write-Step "Restaurando dump en PostgreSQL local..."
    Invoke-LoggedCommand -FilePath $pgRestore -Arguments @(
      "--dbname=$restoreUrl",
      '--clean',
      '--if-exists',
      '--no-owner',
      '--no-acl',
      '--verbose',
      $dumpPath
    ) -LogPath $logPath

    Write-Step "Validando conteos restaurados..."
    $restoreCounts = [ordered]@{}
    foreach ($table in $CriticalTables) {
      if ($null -eq $sourceCounts[$table]) {
        $restoreCounts[$table] = $null
        continue
      }
      $restoreCounts[$table] = [int](Invoke-ScalarQuery -Psql $psql -DatabaseUrl $restoreUrl -Sql "select count(*) from public.$table;" -LogPath $logPath)
      if ($restoreCounts[$table] -ne $sourceCounts[$table]) {
        throw "Conteo no coincide en $table. Origen=$($sourceCounts[$table]) Restore=$($restoreCounts[$table])"
      }
    }

    $validation.restore_validation = 'passed'
    $validation.restore_database = $RestoreDatabase
    $validation.restore_counts = $restoreCounts
  } catch {
    $validation.restore_validation = 'failed'
    $validation.restore_error = Redact-SecretText $_.Exception.Message
    $validation | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $countsPath -Encoding utf8
    throw
  }
}

$validation | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $tmpCountsPath -Encoding utf8

Move-Item -Force -LiteralPath $tmpCountsPath -Destination $countsPath

Write-Step "Aplicando retención de $RetentionMonths respaldos mensuales..."
Get-ChildItem -LiteralPath $BackupRoot -Filter 'portales_*.dump' |
  Sort-Object LastWriteTime -Descending |
  Select-Object -Skip $RetentionMonths |
  ForEach-Object {
    $prefix = $_.BaseName
    Get-ChildItem -LiteralPath $BackupRoot -Filter "$prefix.*" | Remove-Item -Force
  }

"=== Backup finalizado $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===" | Out-File -FilePath $logPath -Append -Encoding utf8
Write-Step "Backup listo: $dumpPath"
