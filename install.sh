#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════╗
# ║          Maccopy — Installer v3                    ║
# ║  Downloads pre-built DMG when available, builds from        ║
# ║  source as fallback. Requires macOS 14+.                    ║
# ╚══════════════════════════════════════════════════════════════╝
set -euo pipefail

APP_NAME="Maccopy"
BUNDLE_ID="com.maccopy.maccopy"
INSTALL_DIR="$HOME/Applications"
APP_BUNDLE="$INSTALL_DIR/$APP_NAME.app"
LAUNCH_AGENT_PLIST="$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"
GITHUB_REPO="maccopy/maccopy"
RELEASE_TAG_PATTERN='^v[0-9]+\.[0-9]+\.[0-9]+$'
GITHUB_API="https://api.github.com/repos/$GITHUB_REPO/releases/latest"

# ── Colours ───────────────────────────────────────────────────────────────────
BOLD=$'\033[1m'; DIM=$'\033[2m'; RESET=$'\033[0m'
BLUE=$'\033[0;34m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'
RED=$'\033[0;31m'; CYAN=$'\033[0;36m'

step()  { echo; echo "${BOLD}${BLUE}▶ $*${RESET}"; }
ok()    { echo "  ${GREEN}✓${RESET}  $*"; }
warn()  { echo "  ${YELLOW}⚠${RESET}  $*"; }
fail()  { echo "  ${RED}✗${RESET}  $*" >&2; exit 1; }
dim()   { echo "  ${DIM}$*${RESET}"; }
info()  { echo "  $*"; }

resolve_release_tag() {
    if [[ -n "${MACCOPY_VERSION:-}" ]]; then
        echo "v${MACCOPY_VERSION#v}"
        return
    fi
    curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 5 "$GITHUB_API" 2>/dev/null \
        | grep -o '"tag_name": *"[^"]*"' | head -1 | grep -o '"v[^"]*"$' | tr -d '"'
}

expected_package_sha256() {
    local package_name="$1" checksums_file="$2"
    if [[ -n "${MACCOPY_PKG_SHA256:-}" ]]; then
        echo "$MACCOPY_PKG_SHA256" | tr 'A-F' 'a-f'
        return
    fi
    awk -v name="$package_name" '$2 == name || $2 == "*" name { print $1 }' "$checksums_file" | head -1
}

install_release_package() {
    local tag="$1"
    local version="${tag#v}"
    local package_name="Maccopy-$version.pkg"
    local download_base="https://github.com/$GITHUB_REPO/releases/download/$tag"
    local work_dir
    work_dir="$(mktemp -d)"

    info "Found release ${BOLD}$tag${RESET}"
    info "Downloading $package_name and SHA256SUMS…"
    if ! curl -fsSL --proto '=https' --tlsv1.2 "$download_base/$package_name" -o "$work_dir/$package_name" \
        || ! curl -fsSL --proto '=https' --tlsv1.2 "$download_base/SHA256SUMS" -o "$work_dir/SHA256SUMS"; then
        rm -rf "$work_dir"
        warn "Download failed — will build from source"
        return 1
    fi

    local expected actual
    expected="$(expected_package_sha256 "$package_name" "$work_dir/SHA256SUMS")"
    actual="$(shasum -a 256 "$work_dir/$package_name" | awk '{print $1}')"
    if [[ ! "$expected" =~ ^[0-9a-f]{64}$ ]]; then
        rm -rf "$work_dir"
        fail "No valid SHA256 for $package_name in SHA256SUMS. Refusing to install."
    fi
    if [[ "$actual" != "$expected" ]]; then
        rm -rf "$work_dir"
        fail "SHA256 mismatch for $package_name (expected $expected, got $actual). Refusing to install."
    fi
    ok "SHA256 verified: $actual"

    info "Running installer (requires administrator password)…"
    if sudo installer -pkg "$work_dir/$package_name" -target /; then
        rm -rf "$work_dir"
        ok "Installed from package ($tag)"
        return 0
    fi
    rm -rf "$work_dir"
    warn "pkg install failed — will build from source"
    return 1
}

source_version() {
    local tag
    tag="$(git describe --tags --abbrev=0 2>/dev/null || true)"
    if [[ "$tag" =~ $RELEASE_TAG_PATTERN ]]; then
        echo "${tag#v}"
    else
        echo "0.0.0"
    fi
}

# ── Handle --bundle-only flag (called from make_dmg.sh) ───────────────────────
BUNDLE_ONLY=false
for arg in "$@"; do [[ "$arg" == "--bundle-only" ]] && BUNDLE_ONLY=true; done

if $BUNDLE_ONLY; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cd "$SCRIPT_DIR"
    swift build -c release --quiet
    BINARY=".build/release/$APP_NAME"
    [[ -f "$BINARY" ]] || exit 1
    BDST=".build/bundle/$APP_NAME.app"
    mkdir -p "$BDST/Contents/MacOS" "$BDST/Contents/Resources" "$BDST/Contents/Frameworks"
    cp "$BINARY" "$BDST/Contents/MacOS/$APP_NAME"
    chmod +x "$BDST/Contents/MacOS/$APP_NAME"
    ditto ".build/release/Sparkle.framework" "$BDST/Contents/Frameworks/Sparkle.framework"
    ICON_PATH=".build/AppIcon.icns"
    swift Scripts/make_icon.swift "$ICON_PATH" 2>/dev/null && \
        cp "$ICON_PATH" "$BDST/Contents/Resources/AppIcon.icns" || true
    SOURCE_VERSION="$(source_version)"
    cat > "$BDST/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key>    <string>$BUNDLE_ID</string>
  <key>CFBundleName</key>          <string>$APP_NAME</string>
  <key>CFBundleDisplayName</key>   <string>Maccopy</string>
  <key>CFBundleExecutable</key>    <string>$APP_NAME</string>
  <key>CFBundleVersion</key>       <string>$SOURCE_VERSION</string>
  <key>CFBundleShortVersionString</key> <string>$SOURCE_VERSION</string>
  <key>CFBundlePackageType</key>   <string>APPL</string>
  <key>CFBundleIconFile</key>      <string>AppIcon</string>
  <key>LSUIElement</key>           <true/>
  <key>NSPrincipalClass</key>      <string>NSApplication</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSAccessibilityUsageDescription</key>
  <string>Needed to simulate ⌘V and paste items into other apps.</string>
  <key>NSAppleEventsUsageDescription</key>
  <string>Maccopy uses Apple Events to paste clipboard content.</string>
</dict></plist>
PLIST
    codesign --force --deep --sign - "$BDST" 2>/dev/null || true
    exit 0
fi

# ── Banner ────────────────────────────────────────────────────────────────────
clear
echo
echo "${BOLD}${CYAN}╔══════════════════════════════════════════╗"
echo "║      Maccopy  Installer       ║"
echo "╚══════════════════════════════════════════╝${RESET}"
echo

# ── Step 1: macOS version ─────────────────────────────────────────────────────
step "Step 1 — Checking macOS version"
macos_major=$(sw_vers -productVersion | cut -d. -f1)
if [[ "$macos_major" -lt 14 ]]; then
    fail "macOS 14 Sonoma or later required. Found $(sw_vers -productVersion)."
fi
ok "macOS $(sw_vers -productVersion)"

# ── Step 2: Try pre-built binary from GitHub Releases ────────────────────────
step "Step 2 — Checking for pre-built release"
INSTALLED_FROM_PACKAGE=false
RELEASE_TAG=""
if [[ -z "${MACCOPY_FROM_SOURCE:-}" ]] && command -v curl &>/dev/null; then
    RELEASE_TAG="$(resolve_release_tag || true)"
    if [[ "$RELEASE_TAG" =~ $RELEASE_TAG_PATTERN ]]; then
        if install_release_package "$RELEASE_TAG"; then
            INSTALLED_FROM_PACKAGE=true
        fi
    else
        RELEASE_TAG=""
        warn "No release found — will build from source"
    fi
fi

if $INSTALLED_FROM_PACKAGE; then
    APP_BUNDLE="/Applications/$APP_NAME.app"
    BUILT_FROM_SOURCE=false
else
    # ── Step 3b: Build from source (fallback) ─────────────────────────────────
    step "Step 3 — Building from source"

    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"
    if [[ ! -f "$SCRIPT_DIR/Package.swift" ]]; then
        # Running via curl | bash — clone repo first
        CLONE_TMP="$(mktemp -d)"
        info "Cloning repository…"
        CLONE_REF=()
        [[ -n "$RELEASE_TAG" ]] && CLONE_REF=(--branch "$RELEASE_TAG")
        if ! git clone --depth=1 --quiet ${CLONE_REF[@]+"${CLONE_REF[@]}"} "https://github.com/$GITHUB_REPO.git" "$CLONE_TMP" 2>&1; then
            fail "git clone failed. Check internet connection and git installation."
        fi
        # Re-invoke from cloned copy (with source available)
        STATUS=0
        MACCOPY_FROM_SOURCE=1 bash "$CLONE_TMP/install.sh" || STATUS=$?
        rm -rf "$CLONE_TMP"
        exit $STATUS
    fi

    if ! command -v swift &>/dev/null; then
        warn "Swift not found. Launching Xcode Command Line Tools installer…"
        xcode-select --install 2>/dev/null || true
        echo
        fail "Re-run after Xcode Command Line Tools installation completes."
    fi
    ok "Swift $(swift --version 2>&1 | head -1 | awk '{print $NF}')"

    cd "$SCRIPT_DIR"
    dim "swift build -c release"
    swift build -c release --quiet
    BINARY=".build/release/$APP_NAME"
    [[ -f "$BINARY" ]] || fail "Binary not found at $BINARY"
    ok "Build succeeded"

    step "Step 3b — Bundling .app"
    if pgrep -x "$APP_NAME" &>/dev/null; then
        warn "Stopping running instance…"
        pkill -x "$APP_NAME" || true
        sleep 0.6
    fi

    mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$APP_BUNDLE/Contents/Frameworks"
    cp "$BINARY" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
    chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
    rm -rf "$APP_BUNDLE/Contents/Frameworks/Sparkle.framework"
    ditto ".build/release/Sparkle.framework" "$APP_BUNDLE/Contents/Frameworks/Sparkle.framework"

    ICON_PATH="$SCRIPT_DIR/.build/AppIcon.icns"
    if swift "$SCRIPT_DIR/Scripts/make_icon.swift" "$ICON_PATH" 2>/dev/null; then
        cp "$ICON_PATH" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
        ok "App icon generated"
    else
        warn "Icon generation failed — using system default"
        ICON_PATH=""
    fi

    ICON_KEY=""
    [[ -n "${ICON_PATH:-}" && -f "${ICON_PATH:-}" ]] && ICON_KEY="<key>CFBundleIconFile</key><string>AppIcon</string>"
    SOURCE_VERSION="$(source_version)"
    cat > "$APP_BUNDLE/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key>    <string>$BUNDLE_ID</string>
  <key>CFBundleName</key>          <string>$APP_NAME</string>
  <key>CFBundleDisplayName</key>   <string>Maccopy</string>
  <key>CFBundleExecutable</key>    <string>$APP_NAME</string>
  <key>CFBundleVersion</key>       <string>$SOURCE_VERSION</string>
  <key>CFBundleShortVersionString</key> <string>$SOURCE_VERSION</string>
  <key>CFBundlePackageType</key>   <string>APPL</string>
  <key>LSUIElement</key>           <true/>
  <key>NSPrincipalClass</key>      <string>NSApplication</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSAccessibilityUsageDescription</key>
  <string>Needed to simulate ⌘V and paste items into other apps.</string>
  <key>NSAppleEventsUsageDescription</key>
  <string>Maccopy uses Apple Events to paste clipboard content.</string>
  $ICON_KEY
</dict></plist>
PLIST

    codesign --force --deep --sign - "$APP_BUNDLE" 2>/dev/null && ok "Code signed (ad-hoc)" || warn "Code sign skipped"
    ok "Bundle created at $APP_BUNDLE"
    BUILT_FROM_SOURCE=true
fi

# ── Step 4: LaunchAgent ───────────────────────────────────────────────────────
step "Step 4 — Setting up login item"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$LAUNCH_AGENT_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>             <string>$BUNDLE_ID</string>
  <key>ProgramArguments</key>
  <array><string>$APP_BUNDLE/Contents/MacOS/$APP_NAME</string></array>
  <key>RunAtLoad</key>         <false/>
  <key>KeepAlive</key>         <false/>
  <key>StandardOutPath</key>   <string>$HOME/Library/Logs/$APP_NAME.log</string>
  <key>StandardErrorPath</key> <string>$HOME/Library/Logs/$APP_NAME.log</string>
</dict>
</plist>
PLIST
launchctl unload "$LAUNCH_AGENT_PLIST" 2>/dev/null || true
ok "LaunchAgent installed (enable auto-login in app Preferences)"

# ── Step 5: Permissions ───────────────────────────────────────────────────────
step "Step 5 — Permissions"
echo
echo "  Maccopy needs ${BOLD}two permissions${RESET} to work fully:"
echo
echo "  ${BOLD}1. Accessibility${RESET}       — simulate ⌘V keystroke to paste into apps"
echo "  ${BOLD}2. Input Monitoring${RESET}    — detect the global hotkey (⌘⇧V)"
echo
echo "  The in-app Setup Wizard will guide you through both."
echo "  Or grant manually: System Settings → Privacy & Security"
echo

read -r -p "  Open System Settings now? [Y/n] " open_prefs
if [[ ! "$open_prefs" =~ ^[Nn] ]]; then
    open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    sleep 0.8
    open "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
    ok "System Settings opened"
else
    warn "Grant permissions manually when prompted by the Setup Wizard"
fi

# ── Step 6: Launch ────────────────────────────────────────────────────────────
step "Step 6 — Launching Maccopy"
defaults delete "$BUNDLE_ID" hasCompletedSetup 2>/dev/null || true
open "$APP_BUNDLE"
sleep 1.2
ok "Maccopy launched — Setup Wizard will appear shortly"

# ── Done ──────────────────────────────────────────────────────────────────────
echo
echo "${BOLD}${GREEN}╔══════════════════════════════════════════╗"
echo "║      Installation complete! 🎉          ║"
echo "╚══════════════════════════════════════════╝${RESET}"
echo
echo "  ${BOLD}Getting started:${RESET}"
echo "  ${DIM}• Click the clipboard icon in the menu bar"
echo "  • Or press ⌘⇧V from any app"
echo "  • The Setup Wizard will open automatically${RESET}"
echo
echo "  ${BOLD}Installed:${RESET}   $APP_BUNDLE"
echo "  ${BOLD}Logs:${RESET}        ~/Library/Logs/$APP_NAME.log"
echo "  ${BOLD}Uninstall:${RESET}   bash uninstall.sh"
if ${BUILT_FROM_SOURCE:-false}; then
    echo "  ${DIM}Built from source — next install will download pre-built binary${RESET}"
fi
echo
