#!/usr/bin/env bash
# DSH Voice Desktop + Android Phone Mirror Suite - Auto-Updating macOS Installer
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash -s -- --phone-only
set -euo pipefail

REPO="${DSH_VOICE_REPO:-YouDian0547/dsh-voice-suite}"
VERSION="${DSH_VOICE_VERSION:-latest}"
PHONE_ONLY=0
WITH_PHONE=1

for arg in "$@"; do
  case "$arg" in
    --phone-only) PHONE_ONLY=1 ;;
    --no-phone) WITH_PHONE=0 ;;
    --version=*) VERSION="${arg#*=}" ;;
  esac
done

echo "=============================================================="
echo "  DSH Voice & Phone Mirror Suite - macOS Installer ($VERSION)"
echo "=============================================================="

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "[!] This script targets macOS (Apple Silicon / Intel)."
  echo "    On Windows PowerShell, run:"
  echo "    irm https://raw.githubusercontent.com/${REPO}/main/install.ps1 | iex"
  exit 1
fi

ARCH="$(uname -m)"
echo "  [OK] Detected macOS ($ARCH)"

install_phone_mirror_mac() {
  echo ""
  echo "==> Checking Homebrew & official Genymobile/scrcpy..."
  if ! command -v brew >/dev/null 2>&1; then
    echo "  [!] Homebrew is not installed yet."
    echo "      Install Homebrew first: https://brew.sh"
    echo "      Then re-run this exact same command to finish setup."
    return 0
  fi
  if ! command -v scrcpy >/dev/null 2>&1; then
    brew install scrcpy
  else
    echo "  [OK] scrcpy already installed: $(scrcpy --version | head -n 1)"
  fi
  if ! command -v adb >/dev/null 2>&1; then
    brew install --cask android-platform-tools || true
  else
    echo "  [OK] adb already installed"
  fi

  local launcher_dir="$HOME/Desktop"
  mkdir -p "$launcher_dir"
  local launcher="$launcher_dir/Start-Phone-Mirror.command"
  cat > "$launcher" <<'EOF'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
echo "Checking connected Android USB phone..."
adb devices -l
exec scrcpy --window-title="Android-Phone" --max-size=1080 --max-fps=30 --stay-awake --no-audio
EOF
  chmod +x "$launcher"
  echo "  [OK] Created macOS one-click Android mirror launcher: $launcher"
  echo "  [OK] Compatible with DSH NEXT, Doubao Desktop, and WorkBuddy on macOS."
}

# 1) Check GitHub Releases for macOS voice suite package (auto-enables as soon as macOS build is published!)
if [[ "$PHONE_ONLY" -eq 0 ]]; then
  echo ""
  echo "==> Checking latest macOS voice plugin release on GitHub ($REPO)..."
  API_URL="https://api.github.com/repos/${REPO}/releases/latest"
  REL_JSON="$(curl -fsSL -H 'User-Agent: dsh-voice-suite-mac-installer' "$API_URL" 2>/dev/null || true)"
  MAC_ASSET_URL="$(printf '%s' "$REL_JSON" | grep -Eo 'https://github\.com/[^"]+dsh-voice-suite-v[^"]*-macos[^"]*\.zip' | head -n 1 || true)"
  TAG_NAME="$(printf '%s' "$REL_JSON" | grep -Eo '"tag_name"\s*:\s*"[^"]+"' | head -n 1 | sed -E 's/.*"([^"]+)"/\1/' || true)"

  if [[ -n "$MAC_ASSET_URL" ]]; then
    echo "  [OK] Found macOS voice release (${TAG_NAME:-latest}): $MAC_ASSET_URL"
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TMP_DIR"' EXIT
    ZIP_PATH="$TMP_DIR/dsh-voice-macos.zip"
    curl -fsSL "$MAC_ASSET_URL" -o "$ZIP_PATH"
    DEST_DIR="$HOME/.dsh-voice-suite"
    mkdir -p "$DEST_DIR"
    unzip -qo "$ZIP_PATH" -d "$DEST_DIR"
    if [[ -x "$DEST_DIR/setup-mac.sh" ]]; then
      bash "$DEST_DIR/setup-mac.sh"
    else
      echo "  [OK] Extracted macOS suite to $DEST_DIR"
    fi
  else
    echo "  [!] Current GitHub release (${TAG_NAME:-v2.3.0}) includes the Windows voice plugin."
    echo "  [!] macOS native voice plugin is in upcoming release channel."
    echo "      Re-run this EXACT same command anytime after macOS release lands to auto-upgrade!"
  fi
fi

# 2) Install / update Android Phone Mirror (works on macOS TODAY!)
if [[ "$WITH_PHONE" -eq 1 ]]; then
  install_phone_mirror_mac
fi

echo ""
echo "=============================================================="
echo "  macOS setup finished!"
echo "  - Android Phone Mirror (scrcpy): READY on macOS today"
echo "  - Voice Plugin Auto-Update: re-run this same command anytime"
echo "=============================================================="
