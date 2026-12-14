#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:?usage: make_appcast.sh <version> <archive> <appcast-output>}"
ARCHIVE_PATH="${2:?usage: make_appcast.sh <version> <archive> <appcast-output>}"
APPCAST_PATH="${3:?usage: make_appcast.sh <version> <archive> <appcast-output>}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SIGN_UPDATE="$ROOT_DIR/.build/artifacts/sparkle/Sparkle/bin/sign_update"
APP_INFO_PLIST="$ROOT_DIR/.build/bundle/Maccopy.app/Contents/Info.plist"
REPOSITORY="${REPOSITORY:-maccopy/maccopy}"
KEY_PLACEHOLDER="REPLACE_WITH_SPARKLE_PUBLIC_ED_KEY"

warn() { echo "::warning::$*"; }
fail() { echo "::error::$*" >&2; exit 1; }

[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Version must look like 1.2.3 (got '$VERSION')"
[[ "$REPOSITORY" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || fail "Unexpected repository name '$REPOSITORY'"
[[ -f "$ARCHIVE_PATH" ]] || fail "Archive not found: $ARCHIVE_PATH"
[[ -x "$SIGN_UPDATE" ]] || fail "sign_update not found at $SIGN_UPDATE (run swift build first)"
[[ -f "$APP_INFO_PLIST" ]] || fail "Info.plist not found at $APP_INFO_PLIST"

PUBLIC_KEY="$(/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' "$APP_INFO_PLIST" 2>/dev/null || true)"
if [[ -z "$PUBLIC_KEY" || "$PUBLIC_KEY" == "$KEY_PLACEHOLDER" ]]; then
    warn "SUPublicEDKey is not configured: skipping appcast, this release ships with auto-update disabled."
    exit 0
fi
if [[ -z "${SPARKLE_PRIVATE_KEY:-}" ]]; then
    warn "SPARKLE_PRIVATE_KEY secret is not set: skipping appcast, existing installs will not see this release."
    exit 0
fi

SIGNATURE="$(printf '%s' "$SPARKLE_PRIVATE_KEY" | "$SIGN_UPDATE" --ed-key-file - -p "$ARCHIVE_PATH")"
[[ "$SIGNATURE" =~ ^[A-Za-z0-9+/]{86}==$ ]] || fail "sign_update returned an unexpected signature"

swift build -c release --product VerifyUpdateSignature --package-path "$ROOT_DIR" >/dev/null
"$ROOT_DIR/.build/release/VerifyUpdateSignature" "$PUBLIC_KEY" "$SIGNATURE" "$ARCHIVE_PATH" \
    || fail "The archive signature does not match SUPublicEDKey: SPARKLE_PRIVATE_KEY and Scripts/sparkle_public_ed_key.txt are not a pair."

LENGTH="$(stat -f%z "$ARCHIVE_PATH")"
ARCHIVE_NAME="$(basename "$ARCHIVE_PATH")"
PUB_DATE="$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')"
DOWNLOAD_URL="https://github.com/$REPOSITORY/releases/download/v$VERSION/$ARCHIVE_NAME"
NOTES_URL="https://github.com/$REPOSITORY/releases/tag/v$VERSION"

cat > "$APPCAST_PATH" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Maccopy</title>
    <link>https://github.com/$REPOSITORY</link>
    <item>
      <title>Version $VERSION</title>
      <pubDate>$PUB_DATE</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
      <sparkle:fullReleaseNotesLink>$NOTES_URL</sparkle:fullReleaseNotesLink>
      <enclosure url="$DOWNLOAD_URL" length="$LENGTH" type="application/octet-stream" sparkle:edSignature="$SIGNATURE"/>
    </item>
  </channel>
</rss>
XML

printf '%s' "$SPARKLE_PRIVATE_KEY" | "$SIGN_UPDATE" --ed-key-file - "$APPCAST_PATH"
printf '%s' "$SPARKLE_PRIVATE_KEY" | "$SIGN_UPDATE" --ed-key-file - --verify "$APPCAST_PATH" \
    || fail "Signed appcast failed verification"

echo "Appcast written to $APPCAST_PATH"
