<#
.SYNOPSIS
  Cleanly uninstalls dsh-voice-assistant from DSH NEXT desktop profile without touching other plugins or presets.
.EXAMPLE
  irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/uninstall.ps1 | iex
#>
[CmdletBinding()]
param(
  [string]$DshHome = '',
  [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Write-Utf8NoBom([string]$Path, [string]$Text) {
  [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

$runningDsh = @(Get-Process 'DSH NEXT' -ErrorAction SilentlyContinue)
if (-not $Force -and $runningDsh.Count -gt 0) {
  Write-Host '[!] DSH NEXT is currently running. Please quit DSH NEXT first.' -ForegroundColor Yellow
  exit 2
}

if (-not $DshHome) {
  $candidates = @(
    $env:DSH_HOME,
    $env:DSH_DESKTOP_NEXT_HOME,
    (Join-Path $env:USERPROFILE '.dsh-next'),
    (Join-Path $env:USERPROFILE '.dsh'),
    (Join-Path $env:APPDATA 'DSH NEXT\home'),
    (Join-Path $env:LOCALAPPDATA 'DSH NEXT\home'),
    'A:\DSH\dsh-next'
  ) | Where-Object { $_ -and (Test-Path (Join-Path $_ 'profiles\desktop\package.json')) }
  $DshHome = ($candidates | Select-Object -First 1)
}
if (-not $DshHome) { throw 'Could not locate DSH NEXT home. Pass -DshHome "<path>".' }

$profileDir   = Join-Path $DshHome 'profiles\desktop'
$pkgJsonPath  = Join-Path $profileDir 'package.json'
$patchYmlPath = Join-Path $profileDir 'cordis.patch.yml'
$nmLink       = Join-Path $profileDir 'node_modules\dsh-voice-assistant'
$installBase  = Join-Path $DshHome 'plugins\dsh-voice-assistant'

if (Test-Path $nmLink) {
  $it = Get-Item $nmLink -Force
  if ($it.Attributes -band [IO.FileAttributes]::ReparsePoint) { cmd /c rmdir "$nmLink" | Out-Null }
  else { Remove-Item $nmLink -Recurse -Force }
}

if (Test-Path $pkgJsonPath) {
  $pkgObj = [System.IO.File]::ReadAllText($pkgJsonPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
  if ($pkgObj.dependencies -and ($pkgObj.dependencies.PSObject.Properties.Name -contains 'dsh-voice-assistant')) {
    $pkgObj.dependencies.PSObject.Properties.Remove('dsh-voice-assistant')
  }
  if ($pkgObj.dsh -and $pkgObj.dsh.profile -and $pkgObj.dsh.profile.bundles) {
    $pkgObj.dsh.profile.bundles = @($pkgObj.dsh.profile.bundles | Where-Object { $_ -ne 'dsh-voice-assistant' })
  }
  Write-Utf8NoBom -Path $pkgJsonPath -Text (($pkgObj | ConvertTo-Json -Depth 16) + "`n")
}

if (Test-Path $patchYmlPath) {
  $rawYml = [System.IO.File]::ReadAllText($patchYmlPath, [System.Text.Encoding]::UTF8)
  $cleaned = [regex]::Replace($rawYml, "\r?\n?# BEGIN dsh-voice-suite cua-windows[\s\S]*?# END dsh-voice-suite cua-windows\r?\n?", "`n")
  $out = if ($cleaned.Trim().Length -gt 0) { $cleaned.TrimEnd() + "`n" } else { "[]`n" }
  Write-Utf8NoBom -Path $patchYmlPath -Text $out
}

if (Test-Path $installBase) {
  Remove-Item $installBase -Recurse -Force
}

Write-Host '[OK] dsh-voice-assistant cleanly uninstalled. Existing DSH settings and plugins are untouched.' -ForegroundColor Green
