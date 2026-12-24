<#
.SYNOPSIS
  One-click Android USB Phone Mirror Installer & Launcher (powered by official Genymobile/scrcpy).
  Mirrors your physical Android phone as a low-latency native Windows window for DSH Voice Assistant.
.EXAMPLE
  irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/phone-mirror.ps1 | iex
#>
[CmdletBinding()]
param(
  [string]$InstallDir = '',
  [string]$WindowTitle = 'Android-Phone',
  [switch]$NoLaunch
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if (-not $InstallDir) {
  $InstallDir = if (Test-Path 'A:\DSH\dsh-next') { 'A:\DSH\dsh-next\phone-tools' } else { Join-Path $env:LOCALAPPDATA 'DSH-Phone-Tools' }
}
$scrcpyDir = Join-Path $InstallDir 'scrcpy'
$adbExe    = Join-Path $scrcpyDir 'adb.exe'
$scrcpyExe = Join-Path $scrcpyDir 'scrcpy.exe'

if (-not (Test-Path $scrcpyExe)) {
  Write-Host '==> Fetching latest official Genymobile/scrcpy (win64) from GitHub...' -ForegroundColor Cyan
  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/Genymobile/scrcpy/releases/latest' -Headers @{ 'User-Agent' = 'dsh-phone-mirror' } -TimeoutSec 25
  $asset = $rel.assets | Where-Object { $_.name -match '^scrcpy-win64-v.*\.zip$' } | Select-Object -First 1
  if (-not $asset) { throw 'Could not find scrcpy win64 release zip.' }
  $tmp = Join-Path $env:TEMP ("scrcpy-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
  New-Item -ItemType Directory -Path $tmp -Force | Out-Null
  try {
    $zip = Join-Path $tmp $asset.name
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing -TimeoutSec 120
    Expand-Archive -Path $zip -DestinationPath $tmp -Force
    $inner = Get-ChildItem $tmp -Directory | Select-Object -First 1
    if (Test-Path $scrcpyDir) { Remove-Item $scrcpyDir -Recurse -Force }
    Move-Item -Path $inner.FullName -Destination $scrcpyDir
  } finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
  }
  Write-Host "  [OK] Installed scrcpy ($($rel.tag_name)) to $scrcpyDir" -ForegroundColor Green
}

$launcher = Join-Path $InstallDir 'Start-Phone-Mirror.cmd'
$cmdContent = "@echo off`r`nchcp 65001 >nul`r`ncd /d `"$scrcpyDir`"`r`nstart `"`" `"$scrcpyDir\scrcpy-noconsole.vbs`" --window-title=`"$WindowTitle`" --max-size=1080 --max-fps=30 --stay-awake --no-audio`r`n"
[System.IO.File]::WriteAllText($launcher, $cmdContent, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "  [OK] One-click launcher ready: $launcher" -ForegroundColor Green

if ($NoLaunch) { exit 0 }

Write-Host "`n==> Checking connected Android USB device..." -ForegroundColor Cyan
$devs = & $adbExe devices -l
$devs | ForEach-Object { Write-Host "  $_" }
if (($devs -join "`n") -match '\bunauthorized\b') {
  Write-Host "`n[!] Please tap 'Always allow from this computer' -> 'Allow' on your phone, then launch: $launcher" -ForegroundColor Yellow
  exit 0
}
if (($devs -join "`n") -notmatch '\bdevice\b') {
  Write-Host "`n[!] No Android USB device detected. Please check:" -ForegroundColor Yellow
  Write-Host '    1. Developer Options -> USB Debugging ON + Disable Permission Monitoring ON (or USB Debugging Security Settings on Xiaomi)' -ForegroundColor White
  Write-Host '    2. Use a data USB cable and choose "File Transfer" mode on the phone' -ForegroundColor White
  exit 0
}

Write-Host "==> Starting Android mirror window [$WindowTitle] (press Alt+O inside window to turn phone screen off while keeping control)..." -ForegroundColor Green
Start-Process -FilePath 'wscript.exe' -ArgumentList "//nologo `"$scrcpyDir\scrcpy-noconsole.vbs`" --window-title=`"$WindowTitle`" --max-size=1080 --max-fps=30 --stay-awake --no-audio" -WorkingDirectory $scrcpyDir
