$ErrorActionPreference = "Stop"
$pgBin = "C:\Program Files\PostgreSQL\17\bin"
$backendDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$pgData = Join-Path $backendDir ".pgdata"
$pgLog = Join-Path $backendDir "pg.log"
$env:PATH = "$env:USERPROFILE\.cargo\bin;$pgBin;$env:PATH"

$portOpen = Get-NetTCPConnection -LocalPort 5433 -State Listen -ErrorAction SilentlyContinue
if (-not $portOpen) {
    Write-Host "Starting PostgreSQL 17 on port 5433..." -ForegroundColor Cyan
    & "$pgBin\pg_ctl.exe" -D $pgData -l $pgLog -o "-p 5433" start
    Start-Sleep -Seconds 2
} else {
    Write-Host "PostgreSQL 17 is already running on port 5433." -ForegroundColor Green
}

Set-Location $backendDir
Write-Host "Starting Driver Safety Rust Backend on http://127.0.0.1:8090 ..." -ForegroundColor Cyan
cargo run
