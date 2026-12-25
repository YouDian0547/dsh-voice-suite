<#
.SYNOPSIS
  DSH Voice Desktop + Android Phone Mirror Suite - Auto-Updating Windows Installer
.EXAMPLE
  # Install or update to the latest release (Windows PowerShell):
  irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1 | iex
  # Install with Android phone mirror automatically:
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1))) -WithPhone
  # Phone mirror only (compatible with DSH NEXT, Doubao Desktop, WorkBuddy, etc.):
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1))) -PhoneOnly
#>
[CmdletBinding()]
param(
  [string]$Repo = 'YouDian0547/dsh-voice-suite',
  [string]$Version = 'latest',
  [string]$DshHome = '',
  [string]$ZipPath = '',
  [switch]$WithPhone,
  [switch]$PhoneOnly,
  [switch]$SkipDotNetCheck,
  [switch]$NoInteractive,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Write-Utf8NoBom([string]$Path, [string]$Text) {
  [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "  [!] $msg" -ForegroundColor Yellow }

function Assert-VoiceArchive([string]$Archive, [string]$Manifest) {
  $file = [IO.Path]::GetFileName($Archive)
  $rows = @($Manifest -split "\r?\n" | Where-Object {
    $_ -match ('^[0-9a-fA-F]{64}\s+\*?' + [regex]::Escape($file) + '\s*$')
  })
  if ($rows.Count -ne 1) { throw 'Expected exactly one matching SHA256SUMS entry.' }
  $actual = (Get-FileHash -LiteralPath $Archive -Algorithm SHA256 -ErrorAction Stop).Hash
  if ($actual -ne $rows[0].Substring(0,64)) { throw 'SHA-256 mismatch. Installation aborted.' }
  Write-Ok 'SHA-256 verified'
}

function Install-AndroidPhoneMirror([string]$BaseDir, [string]$TmpRoot) {
  Write-Step 'Installing official Genymobile/scrcpy (win64) for Android USB Phone Mirror...'
  $phoneBase = Join-Path $BaseDir 'phone-tools'
  $scrcpyDir = Join-Path $phoneBase 'scrcpy'
  New-Item -ItemType Directory -Path $phoneBase -Force | Out-Null
  $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/Genymobile/scrcpy/releases/latest' -Headers @{ 'User-Agent' = 'dsh-voice-suite-installer' } -TimeoutSec 25
  $asset = $rel.assets | Where-Object { $_.name -match '^scrcpy-win64-v.*\.zip$' } | Select-Object -First 1
  if (-not $asset) {
    Write-Warn 'Could not locate scrcpy win64 asset. You can run phone-mirror.ps1 later.'
    return
  }
  $scZip = Join-Path $TmpRoot $asset.name
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $scZip -UseBasicParsing -TimeoutSec 120
  $scExt = Join-Path $TmpRoot 'scrcpy-ext'
  if (Test-Path $scExt) { Remove-Item $scExt -Recurse -Force }
  Expand-Archive -Path $scZip -DestinationPath $scExt -Force
  $scInner = Get-ChildItem $scExt -Directory | Select-Object -First 1
  if (Test-Path $scrcpyDir) { Remove-Item $scrcpyDir -Recurse -Force }
  Move-Item -Path $scInner.FullName -Destination $scrcpyDir
  $launcher = Join-Path $phoneBase 'Start-Phone-Mirror.cmd'
  $cmdContent = "@echo off`r`nchcp 65001 >nul`r`ncd /d `"$scrcpyDir`"`r`nstart `"`" `"$scrcpyDir\scrcpy-noconsole.vbs`" --window-title=`"Android-Phone`" --max-size=1080 --max-fps=30 --stay-awake --no-audio`r`n"
  Write-Utf8NoBom -Path $launcher -Text $cmdContent
  Write-Ok "scrcpy ($($rel.tag_name)) installed! Launcher: $launcher"
  Write-Ok 'Compatible with DSH NEXT, Doubao Desktop, and WorkBuddy desktop automation.'
}

Write-Host '==============================================================' -ForegroundColor Blue
Write-Host "  DSH Voice Desktop & Phone Mirror Suite Installer ($Version)" -ForegroundColor White
Write-Host '==============================================================' -ForegroundColor Blue

if ([Environment]::OSVersion.Platform -ne 'Win32NT') {
  throw 'This script is for Windows 10/11 (x64). On macOS, run: curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash'
}

$tmpDir = Join-Path $env:TEMP ("dsh-voice-install-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null

try {
  # Phone-only fast path (ideal for Doubao Desktop / WorkBuddy / standalone phone automation)
  if ($PhoneOnly) {
    $phoneRoot = if ($DshHome) { $DshHome } elseif (Test-Path 'A:\DSH\dsh-next') { 'A:\DSH\dsh-next' } else { Join-Path $env:LOCALAPPDATA 'DSH-Voice-Suite' }
    Install-AndroidPhoneMirror -BaseDir $phoneRoot -TmpRoot $tmpDir
    return
  }

  # 1) Ensure DSH NEXT is not running before updating profile
  $runningDsh = @(Get-Process 'DSH NEXT' -ErrorAction SilentlyContinue)
  if (-not $Force -and $runningDsh.Count -gt 0) {
    Write-Warn 'DSH NEXT is currently running. Please quit DSH NEXT from the system tray and re-run this installer.'
    exit 2
  }

  # 2) Auto-detect DSH_HOME & desktop profile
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
  if (-not $DshHome -or -not (Test-Path (Join-Path $DshHome 'profiles\desktop\package.json'))) {
    Write-Warn 'DSH NEXT profile (profiles\desktop\package.json) was not found on this PC.'
    Write-Warn 'If you use Doubao Desktop or WorkBuddy and only need Android Phone Mirror, run with -PhoneOnly or phone-mirror.ps1.'
    throw 'Could not locate DSH NEXT profile. Launch DSH NEXT once first, or pass -DshHome "<path>".'
  }
  $profileDir = Join-Path $DshHome 'profiles\desktop'
  Write-Ok "Located DSH NEXT home: $DshHome"

  # 3) Resolve latest version automatically for continuous updates
  $resolvedVersion = $Version
  $resolvedAssetUrl = ''
  $resolvedShaUrl = ''
  $resolvedAssetName = ''
  if (-not $ZipPath) {
    if ($resolvedVersion -eq 'latest') {
      Write-Step "Checking latest release on GitHub ($Repo)..."
      try {
        $relInfo = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ 'User-Agent' = 'dsh-voice-suite-installer' } -TimeoutSec 20
        if ($relInfo.tag_name) { $resolvedVersion = $relInfo.tag_name }
        $winAsset = $relInfo.assets | Where-Object { $_.name -match '^dsh-voice-suite-v.*-win64\.zip$' } | Select-Object -First 1
        $shaAsset = $relInfo.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1
        if ($winAsset) {
          $resolvedAssetUrl = $winAsset.browser_download_url
          $resolvedAssetName = $winAsset.name
        }
        if ($shaAsset) { $resolvedShaUrl = $shaAsset.browser_download_url }
        Write-Ok "Latest release resolved: $resolvedVersion"
      } catch {
        throw 'Latest version could not be verified. No change was made.'
      }
    }
    if (-not $resolvedAssetName) {
      $verNum = $resolvedVersion.TrimStart('v')
      $resolvedAssetName = "dsh-voice-suite-v$verNum-win64.zip"
      $resolvedAssetUrl  = "https://github.com/$Repo/releases/download/$resolvedVersion/$resolvedAssetName"
      $resolvedShaUrl    = "https://github.com/$Repo/releases/download/$resolvedVersion/SHA256SUMS.txt"
    }
  }

  # 4) Check .NET 10 Desktop Runtime (required by native Windows helpers)
  if (-not $SkipDotNetCheck) {
    Write-Step 'Checking Microsoft .NET 10 Desktop Runtime...'
    $hasNet10 = $false
    $dotnetCmd = Get-Command dotnet -ErrorAction SilentlyContinue
    if ($dotnetCmd) {
      $rt = & dotnet --list-runtimes 2>$null
      if (($rt -join "`n") -match 'Microsoft\.WindowsDesktop\.App\s+10\.') { $hasNet10 = $true }
    }
    if (-not $hasNet10 -and (Test-Path 'C:\Program Files\dotnet\shared\Microsoft.WindowsDesktop.App')) {
      if (Get-ChildItem 'C:\Program Files\dotnet\shared\Microsoft.WindowsDesktop.App' -Directory -Filter '10.*' -ErrorAction SilentlyContinue) {
        $hasNet10 = $true
      }
    }
    if ($hasNet10) {
      Write-Ok '.NET 10 Desktop Runtime is ready.'
    } else {
      Write-Warn '.NET 10 Desktop Runtime not found. Installing via winget...'
      $wg = Get-Command winget -ErrorAction SilentlyContinue
      if ($wg) {
        & winget install --id Microsoft.DotNet.DesktopRuntime.10 --exact --silent --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -eq 0) { Write-Ok '.NET 10 Desktop Runtime installed.' }
        else { Write-Warn 'winget returned non-zero. If helpers fail to launch, install .NET 10 Desktop Runtime (x64) manually.' }
      } else {
        Write-Warn 'winget not found. Please install Microsoft .NET 10 Desktop Runtime (x64) manually.'
      }
    }
  }

  # 5) Download & verify release zip (or use local -ZipPath)
  $installBase = Join-Path $DshHome 'plugins\dsh-voice-assistant'
  $backupDir   = Join-Path $DshHome 'plugins\_dsh-voice-backup'

  $zipFile = $ZipPath
  if (-not $zipFile) {
    Write-Step "Downloading release package ($Repo @ $resolvedVersion)..."
    $zipFile = Join-Path $tmpDir $resolvedAssetName
    Invoke-WebRequest -Uri $resolvedAssetUrl -OutFile $zipFile -UseBasicParsing -TimeoutSec 120
    if (-not $resolvedShaUrl) { throw 'Release has no SHA256SUMS manifest.' }
      $shaResp = Invoke-WebRequest -Uri $resolvedShaUrl -UseBasicParsing -TimeoutSec 30
      $shaTxt = if ($shaResp.Content -is [byte[]]) { [System.Text.Encoding]::UTF8.GetString($shaResp.Content) } else { [string]$shaResp.Content }
    Assert-VoiceArchive $zipFile $shaTxt
  } else {
    $zipFile = (Get-Item -LiteralPath $zipFile -ErrorAction Stop).FullName
    $manifestPath = Join-Path (Split-Path -Parent $zipFile) 'SHA256SUMS.txt'
    Assert-VoiceArchive $zipFile ([IO.File]::ReadAllText($manifestPath))
  }

  # 6) Extract to <DSH_HOME>\plugins\dsh-voice-assistant (preserves existing DPAPI license & Bailian Key!)
  Write-Step 'Extracting and mounting plugin into DSH NEXT...'
  $extDir = Join-Path $tmpDir 'extracted'
  Expand-Archive -Path $zipFile -DestinationPath $extDir -Force
  $pkgInner = if (Test-Path (Join-Path $extDir 'dsh-voice-assistant\package.json')) {
    Join-Path $extDir 'dsh-voice-assistant'
  } elseif (Test-Path (Join-Path $extDir 'package.json')) {
    $extDir
  } else {
    throw 'Invalid release package: package.json not found.'
  }
  $meta = [IO.File]::ReadAllText((Join-Path $pkgInner 'package.json')) | ConvertFrom-Json
  if ($meta.name -ne 'dsh-voice-assistant' -or -not $meta.version) { throw 'Wrong package identity' }
  if ($resolvedVersion -ne 'latest' -and $meta.version -ne $resolvedVersion.TrimStart('v')) { throw 'Version mismatch' }
  foreach ($file in @('host.js','client.js','bin\voice-worker-v4\voice-worker.exe','bin\win-monitor\win-monitor.exe','bin\hud-overlay-v4\hud-overlay.exe')) {
    if (-not (Test-Path -LiteralPath (Join-Path $pkgInner $file) -PathType Leaf)) { throw "Missing component $file" }
  }
  $resolvedVersion = 'v' + $meta.version
  if (Test-Path -LiteralPath $installBase) {
    $existing = Get-Item -LiteralPath $installBase -Force
    if (($existing.Attributes -band [IO.FileAttributes]::ReparsePoint) -or -not $existing.PSIsContainer) {
      throw 'Unexpected installation directory. Original files kept.'
    }
  }

  # 7) Backup & register cleanly in DSH desktop profile
  $pkgJsonPath = Join-Path $profileDir 'package.json'
  $patchYmlPath = Join-Path $profileDir 'cordis.patch.yml'
  $nmDir = Join-Path $profileDir 'node_modules'
  $nmLink = Join-Path $nmDir 'dsh-voice-assistant'
  New-Item -ItemType Directory -Path $nmDir -Force | Out-Null

  $ts = [Guid]::NewGuid().ToString('N')
  $snapshot = Join-Path $backupDir $ts
  New-Item -ItemType Directory -Path $snapshot -Force | Out-Null
  $oldBase = Join-Path $snapshot 'plugin'
  $oldLink = Join-Path $nmDir ('.voice-prev-' + $ts)
  $hadPatch = Test-Path -LiteralPath $patchYmlPath
  Copy-Item -LiteralPath $pkgJsonPath -Destination (Join-Path $snapshot 'package.json')
  if ($hadPatch) { Copy-Item -LiteralPath $patchYmlPath -Destination (Join-Path $snapshot 'cordis.patch.yml') }
  $newBase = $false
  $newLink = $false
  $savedLink = $false
  $savedBase = $false
  try {
    if (Test-Path -LiteralPath $nmLink) {
      $previous = Get-Item -LiteralPath $nmLink -Force
      if ($previous.LinkType -ne 'Junction') { throw 'Unexpected module type. Refusing to overwrite it.' }
      [IO.Directory]::Move($nmLink, $oldLink)
      $savedLink = $true
    }
    if (Test-Path -LiteralPath $installBase) {
      [IO.Directory]::Move($installBase, $oldBase)
      $savedBase = $true
    }
    $newBase = $true
    Copy-Item -LiteralPath $pkgInner -Destination $installBase -Recurse -ErrorAction Stop
    New-Item -ItemType Junction -Path $nmLink -Target $installBase -ErrorAction Stop | Out-Null
    $newLink = $true

  $pkgObj = [System.IO.File]::ReadAllText($pkgJsonPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
  if (-not $pkgObj.dependencies) { $pkgObj | Add-Member -MemberType NoteProperty -Name dependencies -Value ([pscustomobject]@{}) }
  $depSpec = 'link:' + ($installBase -replace '\\', '/')
  if ($pkgObj.dependencies.PSObject.Properties.Name -contains 'dsh-voice-assistant') {
    $pkgObj.dependencies.'dsh-voice-assistant' = $depSpec
  } else {
    $pkgObj.dependencies | Add-Member -MemberType NoteProperty -Name 'dsh-voice-assistant' -Value $depSpec
  }
  $bundles = @($pkgObj.dsh.profile.bundles)
  if ($bundles -notcontains 'dsh-voice-assistant') {
    $pkgObj.dsh.profile.bundles = $bundles + @('dsh-voice-assistant')
  }
  Write-Utf8NoBom -Path $pkgJsonPath -Text (($pkgObj | ConvertTo-Json -Depth 16) + "`n")

  $rawYml = if (Test-Path $patchYmlPath) { [System.IO.File]::ReadAllText($patchYmlPath, [System.Text.Encoding]::UTF8) } else { '' }
  if ($rawYml.Trim() -eq '[]') { $rawYml = '' }
  $rawYml = [regex]::Replace($rawYml, "\r?\n?# BEGIN dsh-voice-assistant v2\.2\.0 cua-windows[\s\S]*?# END dsh-voice-assistant v2\.2\.0 cua-windows\r?\n?", "`n")
  $rawYml = [regex]::Replace($rawYml, "\r?\n?# BEGIN dsh-voice-suite cua-windows[\s\S]*?# END dsh-voice-suite cua-windows\r?\n?", "`n")
  $cuaBlock = @"
# BEGIN dsh-voice-suite cua-windows
- id: cua-windows
  config:
    requireSystemInputApproval: false
    graceMs: 4000
    timeoutMs: 25000
    connectTimeoutMs: 15000
# END dsh-voice-suite cua-windows
"@
  $ymlOut = if ($rawYml.Trim().Length -gt 0) { ($rawYml.TrimEnd()) + "`n" + $cuaBlock + "`n" } else { $cuaBlock + "`n" }
  Write-Utf8NoBom -Path $patchYmlPath -Text $ymlOut
    if (-not (Test-Path -LiteralPath (Join-Path $nmLink 'host.js'))) { throw 'Module link failed' }
    if ($savedLink -and (Test-Path -LiteralPath $oldLink)) {
      [IO.Directory]::Delete($oldLink, $false)
      $savedLink = $false
    }
    Write-Utf8NoBom -Path (Join-Path $snapshot 'restore.json') -Text (@{ hadBase=$savedBase; hadPatch=$hadPatch } | ConvertTo-Json)
  } catch {
    $original = $_
    if ($newLink) { [IO.Directory]::Move($nmLink, (Join-Path $nmDir ('.voice-failed-' + $ts))) }
    if ($newBase -and (Test-Path -LiteralPath $installBase)) { [IO.Directory]::Move($installBase,(Join-Path $snapshot 'failed-plugin')) }
    if ($savedBase) { [IO.Directory]::Move($oldBase,$installBase) }
    if ($savedLink) { [IO.Directory]::Move($oldLink,$nmLink) }
    Copy-Item -LiteralPath (Join-Path $snapshot 'package.json') -Destination $pkgJsonPath -Force
    if ($hadPatch) {
      Copy-Item -LiteralPath (Join-Path $snapshot 'cordis.patch.yml') -Destination $patchYmlPath -Force
    } elseif (Test-Path -LiteralPath $patchYmlPath) {
      Move-Item -LiteralPath $patchYmlPath -Destination (Join-Path $snapshot 'failed-patch.yml')
    }
    throw $original
  }
  Write-Ok "DSH Voice Assistant ($resolvedVersion) installed/updated -> $installBase. Backup: $snapshot"

  # 8) Optional Android USB Phone Mirror (official Genymobile/scrcpy)
  $doPhone = $WithPhone.IsPresent
  if (-not $doPhone -and -not $NoInteractive) {
    $ans = Read-Host "`nInstall/update official Android USB Phone Mirror (Genymobile/scrcpy)? [Y/n]"
    if (-not $ans -or $ans -match '^[Yy]') { $doPhone = $true }
  }
  if ($doPhone) {
    Install-AndroidPhoneMirror -BaseDir $DshHome -TmpRoot $tmpDir
  }

  Write-Host "`n==============================================================" -ForegroundColor Green
  Write-Host "  Installation / Update complete ($resolvedVersion)!" -ForegroundColor White
  Write-Host '  1. Open DSH NEXT (Liquid Glass wave orb appears on the right of the input box)' -ForegroundColor White
  Write-Host '  2. First-time setup: Right-click the wave orb -> copy Machine ID -> paste License Key & Bailian API Key' -ForegroundColor White
  Write-Host '  3. Updating? Your existing encrypted License Key & API Key are automatically preserved!' -ForegroundColor White
  Write-Host '==============================================================' -ForegroundColor Green
} finally {
  if (Test-Path $tmpDir) { Remove-Item $tmpDir -Recurse -Force -ErrorAction SilentlyContinue }
}
