#!/usr/bin/env bash
# DSH Voice Desktop (dsh-voice-assistant) - Zero-Homebrew macOS Installer (Apple Silicon & Intel)
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash -s -- --force
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash -s -- --dsh-home "/path/to/dsh-home"
set -euo pipefail

REPO="${DSH_VOICE_REPO:-YouDian0547/dsh-voice-suite}"
VERSION="${DSH_VOICE_VERSION:-latest}"
DSH_HOME_ARG=""
FORCE=0
WITH_PHONE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force|-f) FORCE=1; shift ;;
    --with-phone) WITH_PHONE=1; shift ;;
    --version=*) VERSION="${1#*=}"; shift ;;
    --dsh-home=*) DSH_HOME_ARG="${1#*=}"; shift ;;
    --dsh-home)
      if [[ $# -lt 2 ]]; then echo "[!] Missing value for --dsh-home"; exit 1; fi
      DSH_HOME_ARG="$2"; shift 2 ;;
    *) shift ;;
  esac
done

echo "=============================================================="
echo "  DSH Voice Desktop (dsh-voice-assistant) - macOS Installer"
echo "  Zero-Homebrew | Apple Silicon & Intel | Release: $VERSION"
echo "=============================================================="

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "[!] This installer is for macOS (Apple Silicon / Intel)."
  echo "    On Windows PowerShell, run:"
  echo "    irm https://raw.githubusercontent.com/${REPO}/main/install.ps1 | iex"
  exit 1
fi

ARCH="$(uname -m)"
echo "  [OK] Detected macOS ($ARCH)"

curl_retry() {
  local url="$1"
  local out="$2"
  local attempt=1
  while [[ $attempt -le 3 ]]; do
    if curl -fsSL -H 'User-Agent: dsh-voice-suite-mac-installer' --connect-timeout 15 --max-time 120 "$url" -o "$out"; then
      return 0
    fi
    echo "  [!] Download attempt $attempt failed, retrying in 2s..."
    sleep 2
    attempt=$((attempt + 1))
  done
  return 1
}

# 1) Check if DSH NEXT is currently running
if [[ "$FORCE" -eq 0 ]]; then
  if pgrep -if "DSH NEXT" >/dev/null 2>&1 || pgrep -if "deepseek-harness" >/dev/null 2>&1; then
    echo ""
    echo "  [!] DSH NEXT is currently running."
    echo "      Please quit DSH NEXT completely (Cmd+Q or menu bar -> Quit), then re-run this command."
    echo "      (Or pass --force to install anyway and restart DSH NEXT afterward.)"
    exit 1
  fi
fi

# 2) Auto-detect macOS DSH_HOME containing profiles/desktop/package.json
detect_dsh_home() {
  local cand=""
  local candidates=(
    "$DSH_HOME_ARG"
    "${DSH_HOME:-}"
    "${DSH_DESKTOP_NEXT_HOME:-}"
    "$HOME/.dsh-next"
    "$HOME/.dsh"
    "$HOME/Library/Application Support/DSH NEXT/home"
    "$HOME/Library/Application Support/DSH NEXT"
    "$HOME/Library/Application Support/dsh-next/home"
    "$HOME/Library/Application Support/dsh-next"
    "$HOME/Library/Application Support/deepseek-harness/home"
    "$HOME/Library/Application Support/deepseek-harness"
    "$HOME/Library/Application Support/DeepSeek Harness/home"
    "$HOME/Library/Application Support/DeepSeek Harness"
  )
  for cand in "${candidates[@]}"; do
    if [[ -n "$cand" && -f "$cand/profiles/desktop/package.json" ]]; then
      printf '%s' "$cand"
      return 0
    fi
  done

  if [[ -d "$HOME/Library/Application Support" ]]; then
    local found=""
    found="$(find "$HOME/Library/Application Support" -maxdepth 4 -path "*/profiles/desktop/package.json" 2>/dev/null | head -n 1 || true)"
    if [[ -n "$found" ]]; then
      printf '%s' "${found%/profiles/desktop/package.json}"
      return 0
    fi
  fi
  return 1
}

DSH_HOME_DIR="$(detect_dsh_home || true)"
if [[ -z "$DSH_HOME_DIR" ]]; then
  echo ""
  echo "  [!] Could not locate DSH NEXT profile (profiles/desktop/package.json) on this Mac."
  echo "      Please open DSH NEXT at least once so it initializes its profile, then re-run."
  echo "      Or specify it manually with: --dsh-home \"/path/to/dsh-home\""
  exit 1
fi
PROFILE_DIR="$DSH_HOME_DIR/profiles/desktop"
echo "  [OK] Located DSH NEXT home: $DSH_HOME_DIR"

# 3) Resolve GitHub release macOS voice zip & SHA256SUMS.txt
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo ""
echo "==> Resolving latest macOS voice plugin release from GitHub ($REPO)..."
API_URL="https://api.github.com/repos/${REPO}/releases/latest"
if [[ "$VERSION" != "latest" ]]; then
  API_URL="https://api.github.com/repos/${REPO}/releases/tags/${VERSION}"
fi

REL_FILE="$TMP_DIR/release.json"
curl_retry "$API_URL" "$REL_FILE"

MAC_ASSET_URL="$(grep -Eo 'https://github\.com/[^"]+dsh-voice-suite-v[^"]*-macos\.zip' "$REL_FILE" | head -n 1 || true)"
SHA_ASSET_URL="$(grep -Eo 'https://github\.com/[^"]+SHA256SUMS\.txt' "$REL_FILE" | head -n 1 || true)"
TAG_NAME="$(grep -Eo '"tag_name"[[:space:]]*:[[:space:]]*"[^"]+"' "$REL_FILE" | head -n 1 | sed -E 's/.*"([^"]+)"/\1/' || true)"

if [[ -z "$MAC_ASSET_URL" || -z "$SHA_ASSET_URL" ]]; then
  echo "  [!] Could not find macOS voice package in GitHub release (${TAG_NAME:-$VERSION})."
  exit 1
fi

MAC_ASSET_NAME="$(basename "$MAC_ASSET_URL")"
ZIP_PATH="$TMP_DIR/$MAC_ASSET_NAME"
SHA_PATH="$TMP_DIR/SHA256SUMS.txt"

echo "  [OK] Found ${TAG_NAME:-$VERSION}: $MAC_ASSET_NAME"
echo "==> Downloading release package & verifying SHA-256..."
curl_retry "$MAC_ASSET_URL" "$ZIP_PATH"
curl_retry "$SHA_ASSET_URL" "$SHA_PATH"

EXPECTED_SHA="$(awk -v name="$MAC_ASSET_NAME" '$2 == name { print tolower($1); exit }' "$SHA_PATH")"
ACTUAL_SHA="$(shasum -a 256 "$ZIP_PATH" | awk '{ print tolower($1) }')"
if [[ -z "$EXPECTED_SHA" || "$EXPECTED_SHA" != "$ACTUAL_SHA" ]]; then
  echo "  [!] SHA-256 verification failed!"
  echo "      Expected: ${EXPECTED_SHA:-missing}"
  echo "      Actual  : $ACTUAL_SHA"
  exit 1
fi
echo "  [OK] SHA-256 verified ($ACTUAL_SHA)"

# 4) Extract and validate package files
EXT_DIR="$TMP_DIR/extracted"
mkdir -p "$EXT_DIR"
unzip -qo "$ZIP_PATH" -d "$EXT_DIR"

PKG_INNER="$EXT_DIR/dsh-voice-assistant"
if [[ ! -f "$PKG_INNER/package.json" ]]; then
  PKG_INNER="$EXT_DIR"
fi
for req_file in package.json host.js client.js cordis.patch.yml; do
  if [[ ! -f "$PKG_INNER/$req_file" ]]; then
    echo "  [!] Release archive missing required file: $req_file"
    exit 1
  fi
done

# 5) Backup & atomically mount into DSH NEXT profile (preserves existing encrypted license & API key!)
INSTALL_BASE="$DSH_HOME_DIR/plugins/dsh-voice-assistant"
BACKUP_DIR="$DSH_HOME_DIR/plugins/_dsh-voice-backup/$(date +%Y%m%d-%H%M%S)"
NM_DIR="$PROFILE_DIR/node_modules"
NM_LINK="$NM_DIR/dsh-voice-assistant"
PKG_JSON="$PROFILE_DIR/package.json"

mkdir -p "$DSH_HOME_DIR/plugins" "$BACKUP_DIR" "$NM_DIR"
cp "$PKG_JSON" "$BACKUP_DIR/package.json"
if [[ -d "$INSTALL_BASE" ]]; then
  mv "$INSTALL_BASE" "$BACKUP_DIR/plugin"
fi

cp -R "$PKG_INNER" "$INSTALL_BASE"
rm -rf "$NM_LINK"
ln -s "$INSTALL_BASE" "$NM_LINK"

# Update profiles/desktop/package.json cleanly using python3 or node
if command -v python3 >/dev/null 2>&1; then
  python3 - "$PKG_JSON" "$INSTALL_BASE" <<'PYEOF'
import json, sys
pkg_path, install_base = sys.argv[1], sys.argv[2]
with open(pkg_path, 'r', encoding='utf-8') as f:
    data = json.load(f)
deps = data.setdefault('dependencies', {})
deps['dsh-voice-assistant'] = 'link:' + install_base
dsh = data.setdefault('dsh', {})
prof = dsh.setdefault('profile', {})
bundles = prof.setdefault('bundles', [])
if 'dsh-voice-assistant' not in bundles:
    bundles.append('dsh-voice-assistant')
tmp = pkg_path + '.tmp'
with open(tmp, 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write('\n')
import os
os.replace(tmp, pkg_path)
PYEOF
elif command -v node >/dev/null 2>&1; then
  node - "$PKG_JSON" "$INSTALL_BASE" <<'JSEOF'
const fs = require('fs');
const [pkgPath, installBase] = process.argv.slice(2);
const data = JSON.parse(fs.readFileSync(pkgPath, 'utf8'));
data.dependencies = data.dependencies || {};
data.dependencies['dsh-voice-assistant'] = 'link:' + installBase;
data.dsh = data.dsh || {};
data.dsh.profile = data.dsh.profile || {};
data.dsh.profile.bundles = Array.isArray(data.dsh.profile.bundles) ? data.dsh.profile.bundles : [];
if (!data.dsh.profile.bundles.includes('dsh-voice-assistant')) {
  data.dsh.profile.bundles.push('dsh-voice-assistant');
}
fs.writeFileSync(pkgPath + '.tmp', JSON.stringify(data, null, 2) + '\n', 'utf8');
fs.renameSync(pkgPath + '.tmp', pkgPath);
JSEOF
else
  echo "  [!] Neither python3 nor node found to update package.json."
  exit 1
fi

echo "  [OK] Installed dsh-voice-assistant (${TAG_NAME:-$VERSION}) -> $INSTALL_BASE"
echo "  [OK] Backup saved -> $BACKUP_DIR"

# 6) Optional Android phone MCP only when explicitly requested via --with-phone
if [[ "$WITH_PHONE" -eq 1 ]]; then
  echo ""
  echo "==> Installing optional Android Phone MCP (--with-phone)..."
  curl -fsSL "https://raw.githubusercontent.com/${REPO}/main/install-phone-mcp.sh" | bash -s -- --mount-dsh
fi

echo ""
echo "=============================================================="
echo "  macOS Voice Desktop setup complete (${TAG_NAME:-$VERSION})!"
echo "  1. Open DSH NEXT (Liquid Glass wave orb appears on the right of the input box)."
echo "  2. Click the wave orb -> copy Machine ID -> paste License Key & Bailian API Key."
echo "  3. First mic use: allow DSH NEXT in System Settings -> Privacy & Security -> Microphone."
echo "  4. Upgrading? Your existing encrypted License Key & API Key are preserved!"
echo "=============================================================="
