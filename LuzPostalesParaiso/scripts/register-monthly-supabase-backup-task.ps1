param(
  [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
  [string]$TaskName = 'PortalesParaiso-SupabaseBackup-Mensual',
  [string]$BackupRoot = 'C:\SoftwareProyects\Personales\AppLuz\BackUpSupabase',
  [string]$RunTime = '02:00',
  [int]$DayOfMonth = 1
)

$ErrorActionPreference = 'Stop'

$backupCommand = Join-Path $ProjectRoot 'scripts\run-monthly-supabase-backup.cmd'
if (-not (Test-Path -LiteralPath $backupCommand)) {
  throw "No existe $backupCommand"
}

$taskCommand = "`"$backupCommand`""

schtasks /Create `
  /TN $TaskName `
  /TR $taskCommand `
  /SC MONTHLY `
  /D $DayOfMonth `
  /ST $RunTime `
  /F | Out-Null

if ($LASTEXITCODE -ne 0) {
  throw "No se pudo registrar la tarea $TaskName"
}

Write-Host "Tarea registrada: $TaskName"
schtasks /Query /TN $TaskName /V /FO LIST
