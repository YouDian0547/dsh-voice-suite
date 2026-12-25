#!/usr/bin/env bash
# Universal Android Phone Control MCP Installer for macOS (Apple Silicon & Intel)
# Zero Homebrew required! Downloads official Genymobile/scrcpy (includes adb) directly.
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.sh | bash -s -- --mount-workbuddy
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.sh | bash -s -- --mount-dsh
set -euo pipefail

REPO="${DSH_VOICE_REPO:-YouDian0547/dsh-voice-suite}"
VERSION="${DSH_VOICE_VERSION:-latest}"
INSTALL_DIR="${DSH_PHONE_INSTALL_DIR:-}"
DSH_HOME_ARG="${DSH_HOME:-}"
MOUNT_WORKBUDDY=0
MOUNT_DSH=0
SKIP_PHONE_TOOLS=0

for arg in "$@"; do
  case "$arg" in
    --mount-workbuddy) MOUNT_WORKBUDDY=1 ;;
    --mount-dsh) MOUNT_DSH=1 ;;
    --skip-phone-tools) SKIP_PHONE_TOOLS=1 ;;
    --dsh-home=*) DSH_HOME_ARG="${arg#*=}" ;;
    --install-dir=*) INSTALL_DIR="${arg#*=}" ;;
    --version=*) VERSION="${arg#*=}" ;;
  esac
done

export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.nvm/current/bin:$PATH"

echo "=============================================================="
echo "  Universal Android Phone Control MCP Installer (macOS)"
echo "  Compatible with: Doubao Work / WorkBuddy / DSH NEXT / Cursor"
echo "=============================================================="

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "[!] This script is for macOS (Apple Silicon / Intel)."
  echo "    On Windows PowerShell, run:"
  echo "    irm https://raw.githubusercontent.com/${REPO}/main/install-phone-mcp.ps1 | iex"
  exit 1
fi

ARCH="$(uname -m)"
echo "  [OK] Detected macOS (${ARCH})"

# 1) Locate Node.js >= 18
NODE_BIN=""
for cand in "$(command -v node 2>/dev/null || true)" /opt/homebrew/bin/node /usr/local/bin/node; do
  if [[ -n "$cand" && -x "$cand" ]]; then
    NODE_BIN="$cand"
    break
  fi
done
if [[ -z "$NODE_BIN" && -d "$HOME/.nvm/versions/node" ]]; then
  NODE_BIN="$(ls -1d "$HOME/.nvm/versions/node"/v*/bin/node 2>/dev/null | sort -V | tail -n 1 || true)"
fi
if [[ -z "$NODE_BIN" ]]; then
  echo "[!] Node.js (>= 20) is required."
  if command -v brew >/dev/null 2>&1; then
    echo "==> Installing Node.js via Homebrew..."
    brew install node
    NODE_BIN="$(command -v node)"
  else
    echo "    Please install Node.js LTS from https://nodejs.org (macOS .pkg) and re-run."
    exit 1
  fi
fi
echo "  [OK] Node.js found: ${NODE_BIN} ($("${NODE_BIN}" -v))"

# 2) Resolve DSH_HOME if --mount-dsh requested
if [[ "$MOUNT_DSH" -eq 1 && -z "$DSH_HOME_ARG" ]]; then
  for cand in \
    "${DSH_DESKTOP_NEXT_HOME:-}" \
    "$HOME/.dsh-next" \
    "$HOME/.dsh" \
    "$HOME/Library/Application Support/DSH NEXT/home"
  do
    if [[ -n "$cand" && -f "$cand/profiles/desktop/package.json" ]]; then
      DSH_HOME_ARG="$cand"
      break
    fi
  done
  if [[ -z "$DSH_HOME_ARG" ]]; then
    echo "  [!] Could not auto-detect DSH NEXT desktop profile. Continuing standalone install."
    MOUNT_DSH=0
  fi
fi

if [[ -z "$INSTALL_DIR" ]]; then
  if [[ "$MOUNT_DSH" -eq 1 && -n "$DSH_HOME_ARG" ]]; then
    INSTALL_DIR="${DSH_HOME_ARG}/plugins/dsh-phone-mcp"
  else
    INSTALL_DIR="$HOME/.dsh-voice-suite/phone-mcp"
  fi
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# 3) Download latest dsh-phone-mcp zip + strict SHA-256 verification
echo ""
echo "==> Checking latest release on GitHub (${REPO})..."
API_URL="https://api.github.com/repos/${REPO}/releases/latest"
if [[ "$VERSION" != "latest" ]]; then
  API_URL="https://api.github.com/repos/${REPO}/releases/tags/${VERSION}"
fi
REL_JSON="$(curl -fsSL --retry 3 --retry-delay 2 -H 'User-Agent: dsh-phone-mcp-mac-installer' "$API_URL")"
ZIP_URL="$(printf '%s' "$REL_JSON" | "$NODE_BIN" -e "const r=JSON.parse(require('fs').readFileSync(0,'utf8')); const a=(r.assets||[]).find(x=>/^dsh-phone-mcp-v.*\.zip$/.test(x.name)); if(!a) process.exit(1); console.log(a.browser_download_url);")"
ZIP_NAME="$(printf '%s' "$REL_JSON" | "$NODE_BIN" -e "const r=JSON.parse(require('fs').readFileSync(0,'utf8')); const a=(r.assets||[]).find(x=>/^dsh-phone-mcp-v.*\.zip$/.test(x.name)); console.log(a.name);")"
SHA_URL="$(printf '%s' "$REL_JSON" | "$NODE_BIN" -e "const r=JSON.parse(require('fs').readFileSync(0,'utf8')); const a=(r.assets||[]).find(x=>x.name==='SHA256SUMS.txt'); if(!a) process.exit(1); console.log(a.browser_download_url);")"

ZIP_FILE="${TMP_DIR}/${ZIP_NAME}"
SHA_FILE="${TMP_DIR}/SHA256SUMS.txt"
echo "==> Downloading ${ZIP_NAME}..."
curl -fsSL --retry 3 --retry-delay 2 "$ZIP_URL" -o "$ZIP_FILE"
curl -fsSL --retry 3 --retry-delay 2 "$SHA_URL" -o "$SHA_FILE"

EXPECTED_SHA="$(awk -v f="$ZIP_NAME" '$2 == f || $2 == "*"f { print tolower($1) }' "$SHA_FILE" | head -n 1)"
ACTUAL_SHA="$(shasum -a 256 "$ZIP_FILE" | awk '{ print tolower($1) }')"
if [[ -z "$EXPECTED_SHA" || "$EXPECTED_SHA" != "$ACTUAL_SHA" ]]; then
  echo "[!] SHA-256 verification failed! Expected=${EXPECTED_SHA:-none} Actual=${ACTUAL_SHA}"
  exit 1
fi
echo "  [OK] SHA-256 verified"

# 4) Extract obfuscated dsh-phone-mcp.mjs cleanly
echo "==> Installing to ${INSTALL_DIR}..."
EXT_DIR="${TMP_DIR}/ext"
unzip -qo "$ZIP_FILE" -d "$EXT_DIR"
SRC_INNER="$EXT_DIR"
if [[ -f "${EXT_DIR}/dsh-phone-mcp/dsh-phone-mcp.mjs" ]]; then
  SRC_INNER="${EXT_DIR}/dsh-phone-mcp"
fi
mkdir -p "$(dirname "$INSTALL_DIR")"
rm -rf "$INSTALL_DIR"
cp -R "$SRC_INNER" "$INSTALL_DIR"
ENTRY_SCRIPT="${INSTALL_DIR}/dsh-phone-mcp.mjs"
chmod +x "$ENTRY_SCRIPT"
echo "  [OK] Installed -> ${ENTRY_SCRIPT}"

# 5) Ensure official Genymobile/scrcpy + adb (ZERO Homebrew required!)
if [[ "$SKIP_PHONE_TOOLS" -eq 0 ]]; then
  PHONE_TOOLS_DIR="$HOME/.dsh-voice-suite/phone-tools/scrcpy"
  if [[ -x "${PHONE_TOOLS_DIR}/scrcpy" && -x "${PHONE_TOOLS_DIR}/adb" ]]; then
    echo "  [OK] Found existing scrcpy + adb: ${PHONE_TOOLS_DIR}"
  elif command -v scrcpy >/dev/null 2>&1 && command -v adb >/dev/null 2>&1; then
    echo "  [OK] Found system scrcpy + adb: $(command -v scrcpy)"
  else
    echo ""
    echo "==> Downloading official Genymobile/scrcpy + adb for macOS (${ARCH})..."
    SC_ARCH="aarch64"
    if [[ "$ARCH" == "x86_64" ]]; then SC_ARCH="x86_64"; fi
    SC_JSON="$(curl -fsSL --retry 3 --retry-delay 2 -H 'User-Agent: dsh-phone-mcp-mac-installer' 'https://api.github.com/repos/Genymobile/scrcpy/releases/latest')"
    SC_URL="$(printf '%s' "$SC_JSON" | "$NODE_BIN" -e "const r=JSON.parse(require('fs').readFileSync(0,'utf8')); const re=new RegExp('^scrcpy-macos-${SC_ARCH}-v.*\\.tar\\.gz$'); const a=(r.assets||[]).find(x=>re.test(x.name)); if(!a) process.exit(1); console.log(a.browser_download_url);")"
    SC_TAR="${TMP_DIR}/scrcpy-mac.tar.gz"
    curl -fsSL --retry 3 --retry-delay 2 "$SC_URL" -o "$SC_TAR"
    SC_EXT="${TMP_DIR}/sc-ext"
    mkdir -p "$SC_EXT"
    tar -xzf "$SC_TAR" -C "$SC_EXT"
    SC_INNER="$(find "$SC_EXT" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
    mkdir -p "$(dirname "$PHONE_TOOLS_DIR")"
    rm -rf "$PHONE_TOOLS_DIR"
    mv "$SC_INNER" "$PHONE_TOOLS_DIR"
    chmod +x "${PHONE_TOOLS_DIR}/scrcpy" "${PHONE_TOOLS_DIR}/adb" 2>/dev/null || true
    # Clear macOS Gatekeeper quarantine attribute so adb/scrcpy launch smoothly without popups
    xattr -dr com.apple.quarantine "$PHONE_TOOLS_DIR" 2>/dev/null || true
    echo "  [OK] Installed scrcpy + adb -> ${PHONE_TOOLS_DIR}"
  fi
fi

# 6a) Optional auto-mount into WorkBuddy (~/.workbuddy/mcp.json)
if [[ "$MOUNT_WORKBUDDY" -eq 1 ]]; then
  echo ""
  echo "==> Mounting phone-assistant into WorkBuddy ($HOME/.workbuddy/mcp.json)..."
  mkdir -p "$HOME/.workbuddy"
  WB_MCP="$HOME/.workbuddy/mcp.json"
  WB_MCP="$WB_MCP" NODE_BIN="$NODE_BIN" ENTRY_SCRIPT="$ENTRY_SCRIPT" "$NODE_BIN" -e '
    const fs = require("fs");
    const fp = process.env.WB_MCP;
    let obj = {};
    try { if (fs.existsSync(fp)) obj = JSON.parse(fs.readFileSync(fp, "utf8")); } catch {}
    if (!obj || typeof obj !== "object") obj = {};
    if (!obj.mcpServers || typeof obj.mcpServers !== "object") obj.mcpServers = {};
    obj.mcpServers["phone-assistant"] = {
      command: process.env.NODE_BIN,
      args: [process.env.ENTRY_SCRIPT],
      disabled: false,
    };
    fs.writeFileSync(fp, JSON.stringify(obj, null, 2) + "\n", "utf8");
  '
  echo "  [OK] Mounted phone-assistant -> ${WB_MCP}"
fi

# 6b) Optional auto-mount into DSH NEXT (cordis.patch.yml)
if [[ "$MOUNT_DSH" -eq 1 && -n "$DSH_HOME_ARG" ]]; then
  echo ""
  echo "==> Mounting dsh-phone MCP into DSH NEXT (${DSH_HOME_ARG})..."
  PATCH_FILE="${DSH_HOME_ARG}/profiles/desktop/cordis.patch.yml"
  mkdir -p "$(dirname "$PATCH_FILE")"
  PATCH_FILE="$PATCH_FILE" NODE_BIN="$NODE_BIN" ENTRY_SCRIPT="$ENTRY_SCRIPT" DSH_HOME_ARG="$DSH_HOME_ARG" "$NODE_BIN" -e '
    const fs = require("fs");
    const fp = process.env.PATCH_FILE;
    let raw = fs.existsSync(fp) ? fs.readFileSync(fp, "utf8") : "";
    if (raw.trim() === "[]") raw = "";
    raw = raw.replace(/\r?\n?# BEGIN dsh-phone-mcp[\s\S]*?# END dsh-phone-mcp\r?\n?/g, "\n").trimEnd();
    const block = [
      "# BEGIN dsh-phone-mcp",
      "- id: mcp-manager",
      "  config:",
      "    servers:",
      "      dsh-phone:",
      "        transport: stdio",
      `        command: ${JSON.stringify(process.env.NODE_BIN)}`,
      "        args:",
      `          - ${JSON.stringify(process.env.ENTRY_SCRIPT)}`,
      "        env:",
      `          DSH_HOME: ${JSON.stringify(process.env.DSH_HOME_ARG)}`,
      "        enabled: true",
      "        toolLoading: eager",
      "# END dsh-phone-mcp",
    ].join("\n");
    const out = raw ? `${raw}\n${block}\n` : `${block}\n`;
    fs.writeFileSync(fp, out, "utf8");
  '
  echo "  [OK] Mounted dsh-phone -> ${PATCH_FILE}"
fi

# 7) Print Machine ID & exact STDIO MCP config
MID="$("$NODE_BIN" "$ENTRY_SCRIPT" --machine-id | tr -d '\r\n')"
CN_NAME="$("$NODE_BIN" -e 'process.stdout.write("\u624B\u673A\u52A9\u624B")')"
echo ""
echo "=============================================================="
echo "  ${CN_NAME} (dsh-phone-mcp) macOS installation complete!"
echo "  Machine ID  : ${MID}"
echo "  Universal STDIO MCP Config (Doubao Work / WorkBuddy / DSH / Cursor):"
echo "    Name      : ${CN_NAME}"
echo "    Transport : STDIO"
echo "    Command   : ${NODE_BIN}"
echo "    Args      : ${ENTRY_SCRIPT}"
if [[ -n "$DSH_HOME_ARG" ]]; then
  echo "    Env       : DSH_HOME=${DSH_HOME_ARG}"
fi
echo "=============================================================="
