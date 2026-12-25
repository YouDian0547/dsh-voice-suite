<#
.SYNOPSIS
  Universal Android Phone Control MCP Plugin Installer (Doubao Work / WorkBuddy / DSH NEXT)
.EXAMPLE
  # Install standalone (Doubao Work / WorkBuddy / Official DSH / Cursor):
  irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1 | iex
  # Auto-mount into WorkBuddy (~/.workbuddy/mcp.json):
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1))) -MountWorkBuddy
  # Auto-mount into DSH NEXT:
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1))) -MountDsh
#>
[CmdletBinding()]
param(
  [string]$Repo = 'YouDian0547/dsh-voice-suite',
  [string]$Version = 'latest',
  [string]$InstallDir = '',
  [string]$DshHome = '',
  [string]$ZipPath = '',
  [switch]$MountDsh,
  [switch]$MountWorkBuddy,
  [switch]$SkipPhoneTools,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Write-Utf8NoBom([string]$Path, [string]$Text) {
  [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding($false)))
}
function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "  [!] $msg" -ForegroundColor Yellow }

function Assert-ArchiveSha([string]$Archive, [string]$Manifest) {
  $file = [IO.Path]::GetFileName($Archive)
  $rows = @($Manifest -split "\r?\n" | Where-Object {
    $_ -match ('^[0-9a-fA-F]{64}\s+\*?' + [regex]::Escape($file) + '\s*$')
  })
  if ($rows.Count -ne 1) { throw "Expected exactly one matching SHA256SUMS entry for $file." }
  $actual = (Get-FileHash -LiteralPath $Archive -Algorithm SHA256 -ErrorAction Stop).Hash
  if ($actual -ne $rows[0].Substring(0, 64)) { throw 'SHA-256 mismatch. Installation aborted.' }
  Write-Ok 'SHA-256 verified'
}

Write-Host '==============================================================' -ForegroundColor Blue
Write-Host "  Universal Android Phone Control MCP Installer ($Version)" -ForegroundColor White
Write-Host '  Compatible with: Doubao Work / WorkBuddy / DSH NEXT' -ForegroundColor White
Write-Host '==============================================================' -ForegroundColor Blue

if ([Environment]::OSVersion.Platform -ne 'Win32NT') {
  throw 'This script is for Windows 10/11 (x64).'
}

# 1) Verify Node.js >= 18
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if (-not $nodeCmd) {
  throw 'Node.js (>= 20) is required. Install from https://nodejs.org or run: winget install OpenJS.NodeJS.LTS'
}
$nodeExe = $nodeCmd.Source
Write-Ok "Node.js found: $nodeExe"

# 2) Resolve DSH_HOME if -MountDsh requested (supports official DSH NEXT + custom profiles)
if ($MountDsh -and -not $DshHome) {
  $candidates = @(
    $env:DSH_HOME,
    $env:DSH_DESKTOP_NEXT_HOME,
    (Join-Path $env:USERPROFILE '.dsh-next'),
    (Join-Path $env:USERPROFILE '.dsh'),
    (Join-Path $env:APPDATA 'DSH NEXT\home'),
    (Join-Path $env:LOCALAPPDATA 'DSH NEXT\home'),
    (Join-Path $env:USERPROFILE '.dsh-beta'),
    'A:\DSH\dsh-next'
  ) | Where-Object { $_ -and (Test-Path (Join-Path $_ 'profiles\desktop\package.json')) }
  $DshHome = ($candidates | Select-Object -First 1)
  if (-not $DshHome) {
    Write-Warn 'Could not auto-detect DSH NEXT desktop profile. Installing standalone so you can add STDIO MCP in official DSH settings directly.'
    $MountDsh = $false
  }
}
if ($MountDsh -and -not $Force -and @(Get-Process 'DSH NEXT' -ErrorAction SilentlyContinue).Count -gt 0) {
  throw 'DSH NEXT is currently running. Quit DSH NEXT first or omit -MountDsh.'
}

if (-not $InstallDir) {
  if ($DshHome) { $InstallDir = Join-Path $DshHome 'plugins\dsh-phone-mcp' }
  else { $InstallDir = Join-Path $env:LOCALAPPDATA 'DSH-Voice-Suite\phone-mcp' }
}

$tmpDir = Join-Path $env:TEMP ('dsh-phone-mcp-install-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null

try {
  # 3) Download & verify release zip (or local -ZipPath)
  $zipFile = $ZipPath
  if (-not $zipFile) {
    Write-Step "Checking latest Phone MCP release on GitHub ($Repo)..."
    $apiUrl = if ($Version -eq 'latest') { "https://api.github.com/repos/$Repo/releases/latest" } else { "https://api.github.com/repos/$Repo/releases/tags/$Version" }
    $rel = Invoke-RestMethod -Uri $apiUrl -Headers @{ 'User-Agent' = 'dsh-phone-mcp-installer' } -TimeoutSec 20
    $asset = $rel.assets | Where-Object { $_.name -match '^dsh-phone-mcp-v.*\.zip$' } | Select-Object -First 1
    $shaAsset = $rel.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1
    if (-not $asset -or -not $shaAsset) {
      throw 'Release does not contain dsh-phone-mcp zip and SHA256SUMS.txt.'
    }
    $zipFile = Join-Path $tmpDir $asset.name
    Write-Step "Downloading $($asset.name)..."
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zipFile -UseBasicParsing -TimeoutSec 120
    $shaResp = Invoke-WebRequest -Uri $shaAsset.browser_download_url -UseBasicParsing -TimeoutSec 30
    $shaTxt = if ($shaResp.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($shaResp.Content) } else { [string]$shaResp.Content }
    Assert-ArchiveSha $zipFile $shaTxt
  } else {
    $zipFile = (Get-Item -LiteralPath $zipFile -ErrorAction Stop).FullName
    $manifestPath = Join-Path (Split-Path -Parent $zipFile) 'SHA256SUMS.txt'
    Assert-ArchiveSha $zipFile ([IO.File]::ReadAllText($manifestPath))
  }

  # 4) Extract obfuscated dsh-phone-mcp package cleanly
  Write-Step "Installing dsh-phone-mcp -> $InstallDir..."
  $extDir = Join-Path $tmpDir 'ext'
  Expand-Archive -LiteralPath $zipFile -DestinationPath $extDir -Force
  $srcInner = if (Test-Path (Join-Path $extDir 'dsh-phone-mcp\dsh-phone-mcp.mjs')) {
    Join-Path $extDir 'dsh-phone-mcp'
  } elseif (Test-Path (Join-Path $extDir 'dsh-phone-mcp.mjs')) {
    $extDir
  } else {
    throw 'Invalid archive: dsh-phone-mcp.mjs not found.'
  }
  New-Item -ItemType Directory -Path (Split-Path -Parent $InstallDir) -Force | Out-Null
  if (Test-Path -LiteralPath $InstallDir) { Remove-Item -LiteralPath $InstallDir -Recurse -Force }
  Copy-Item -LiteralPath $srcInner -Destination $InstallDir -Recurse -Force
  $entryScript = Join-Path $InstallDir 'dsh-phone-mcp.mjs'
  if (-not (Test-Path -LiteralPath $entryScript)) { throw 'Missing installed dsh-phone-mcp.mjs' }
  Write-Ok "Installed -> $entryScript"

  # 5) Ensure official Genymobile/scrcpy + adb exist unless -SkipPhoneTools
  if (-not $SkipPhoneTools) {
    $existingAdb = @(
      (Join-Path (Split-Path -Parent $InstallDir) 'phone-tools\scrcpy\adb.exe'),
      (Join-Path $env:LOCALAPPDATA 'DSH-Voice-Suite\phone-tools\scrcpy\adb.exe'),
      'A:\DSH-Phone-Tools\scrcpy\adb.exe'
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($existingAdb) {
      Write-Ok "Found existing scrcpy/adb: $existingAdb"
    } else {
      Write-Step 'Installing official Genymobile/scrcpy (win64)...'
      $phoneBase = Join-Path (Split-Path -Parent $InstallDir) 'phone-tools'
      $scrcpyDir = Join-Path $phoneBase 'scrcpy'
      New-Item -ItemType Directory -Path $phoneBase -Force | Out-Null
      $scRel = Invoke-RestMethod -Uri 'https://api.github.com/repos/Genymobile/scrcpy/releases/latest' -Headers @{ 'User-Agent' = 'dsh-phone-mcp-installer' } -TimeoutSec 25
      $scAsset = $scRel.assets | Where-Object { $_.name -match '^scrcpy-win64-v.*\.zip$' } | Select-Object -First 1
      if ($scAsset) {
        $scZip = Join-Path $tmpDir $scAsset.name
        Invoke-WebRequest -Uri $scAsset.browser_download_url -OutFile $scZip -UseBasicParsing -TimeoutSec 120
        $scExt = Join-Path $tmpDir 'sc-ext'
        Expand-Archive -LiteralPath $scZip -DestinationPath $scExt -Force
        $scInner = Get-ChildItem $scExt -Directory | Select-Object -First 1
        if (Test-Path $scrcpyDir) { Remove-Item $scrcpyDir -Recurse -Force }
        Move-Item -Path $scInner.FullName -Destination $scrcpyDir
        Write-Ok "Installed scrcpy ($($scRel.tag_name)) -> $scrcpyDir"
      }
    }
  }

  # 6) Optional auto-mount into DSH NEXT (mcp-manager in cordis.patch.yml)
  if ($MountDsh -and $DshHome) {
    Write-Step "Mounting dsh-phone MCP server into DSH NEXT ($DshHome)..."
    $patchPath = Join-Path $DshHome 'profiles\desktop\cordis.patch.yml'
    $backupDir = Join-Path $DshHome 'plugins\_dsh-phone-mcp-backup'
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    if (Test-Path -LiteralPath $patchPath) {
      $ts = Get-Date -Format 'yyyyMMdd-HHmmss'
      Copy-Item -LiteralPath $patchPath -Destination (Join-Path $backupDir "cordis.patch.yml.$ts.bak") -Force
    }
    $rawYml = if (Test-Path -LiteralPath $patchPath) { [IO.File]::ReadAllText($patchPath, [Text.UTF8Encoding]::new($false)) } else { '' }
    if ($rawYml.Trim() -eq '[]') { $rawYml = '' }
    $rawYml = [regex]::Replace($rawYml, "\r?\n?# BEGIN dsh-phone-mcp[\s\S]*?# END dsh-phone-mcp\r?\n?", "`n")
    $nodeSlash = $nodeExe -replace '\\', '/'
    $scriptSlash = $entryScript -replace '\\', '/'
    $dshHomeSlash = $DshHome -replace '\\', '/'
    $mcpBlock = @"
# BEGIN dsh-phone-mcp
- id: mcp-manager
  config:
    servers:
      dsh-phone:
        transport: stdio
        command: "$nodeSlash"
        args:
          - "$scriptSlash"
        env:
          DSH_HOME: "$dshHomeSlash"
        enabled: true
        toolLoading: eager
# END dsh-phone-mcp
"@
    $ymlOut = if ($rawYml.Trim().Length -gt 0) { ($rawYml.TrimEnd()) + "`n" + $mcpBlock + "`n" } else { $mcpBlock + "`n" }
    Write-Utf8NoBom -Path $patchPath -Text $ymlOut
    Write-Ok "Mounted dsh-phone into DSH NEXT -> $patchPath"
  }

  # 6b) Optional auto-mount into WorkBuddy (~/.workbuddy/mcp.json)
  $wbDir = Join-Path $env:USERPROFILE '.workbuddy'
  if ($MountWorkBuddy -or (Test-Path -LiteralPath $wbDir)) {
    if ($MountWorkBuddy) {
      Write-Step "Mounting phone-assistant MCP into WorkBuddy ($wbDir\mcp.json)..."
      New-Item -ItemType Directory -Path $wbDir -Force | Out-Null
      $wbMcp = Join-Path $wbDir 'mcp.json'
      $wbObj = $null
      if (Test-Path -LiteralPath $wbMcp) {
        try { $wbObj = [IO.File]::ReadAllText($wbMcp, [Text.UTF8Encoding]::new($false)) | ConvertFrom-Json } catch { $wbObj = $null }
      }
      if (-not $wbObj) { $wbObj = [pscustomobject]@{} }
      if (-not ($wbObj.PSObject.Properties.Name -contains 'mcpServers') -or -not $wbObj.mcpServers) {
        $wbObj | Add-Member -NotePropertyName 'mcpServers' -NotePropertyValue ([pscustomobject]@{}) -Force
      }
      $srvDef = [pscustomobject]@{
        command  = $nodeExe
        args     = @($entryScript)
        disabled = $false
      }
      $wbObj.mcpServers | Add-Member -NotePropertyName 'phone-assistant' -NotePropertyValue $srvDef -Force
      Write-Utf8NoBom -Path $wbMcp -Text (($wbObj | ConvertTo-Json -Depth 10) + "`n")
      Write-Ok "Mounted phone-assistant into WorkBuddy -> $wbMcp"
    }
  }

  # 7) Print Machine ID & exact STDIO setup for Doubao Work / WorkBuddy / Official DSH
  $mid = (& $nodeExe $entryScript --machine-id).Trim()
  $cnName = [string]::new([char[]]@(0x624B, 0x673A, 0x52A9, 0x624B))
  Write-Host "`n==============================================================" -ForegroundColor Green
  Write-Host "  $cnName (dsh-phone-mcp) installation complete!" -ForegroundColor White
  Write-Host "  Machine ID  : $mid" -ForegroundColor Yellow
  Write-Host '  Universal STDIO MCP Config (Doubao Work / WorkBuddy / Official DSH / Cursor):' -ForegroundColor White
  Write-Host "    Name      : $cnName" -ForegroundColor Cyan
  Write-Host "    Transport : STDIO" -ForegroundColor White
  Write-Host "    Command   : $nodeExe" -ForegroundColor White
  Write-Host "    Args      : $entryScript" -ForegroundColor White
  if ($DshHome) {
    Write-Host "    Env       : DSH_HOME=$DshHome" -ForegroundColor White
  }
  Write-Host '==============================================================' -ForegroundColor Green
} finally {
  if (Test-Path $tmpDir) { Remove-Item $tmpDir -Recurse -Force -ErrorAction SilentlyContinue }
}
