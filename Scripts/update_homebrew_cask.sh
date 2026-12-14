#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:?usage: update_homebrew_cask.sh <version> <archive-sha256> <cask-file>}"
ARCHIVE_SHA256="${2:?usage: update_homebrew_cask.sh <version> <archive-sha256> <cask-file>}"
CASK_FILE="${3:?usage: update_homebrew_cask.sh <version> <archive-sha256> <cask-file>}"

[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid version '$VERSION'" >&2; exit 1; }
[[ "$ARCHIVE_SHA256" =~ ^[0-9a-f]{64}$ ]] || { echo "Invalid sha256 '$ARCHIVE_SHA256'" >&2; exit 1; }

mkdir -p "$(dirname "$CASK_FILE")"
cat > "$CASK_FILE" <<RUBY
cask "maccopy" do
  version "$VERSION"
  sha256 "$ARCHIVE_SHA256"

  url "https://github.com/maccopy/maccopy/releases/download/v#{version}/Maccopy-#{version}.tar.gz"
  name "Maccopy"
  desc "Menu bar clipboard history manager"
  homepage "https://maccopy.github.io/maccopy/"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: :sonoma

  app "Maccopy.app"

  zap trash: [
    "~/Library/Application Support/Maccopy",
    "~/Library/LaunchAgents/com.maccopy.maccopy.plist",
    "~/Library/Logs/Maccopy.log",
    "~/Library/Preferences/com.maccopy.maccopy.plist",
  ]
end
RUBY
echo "Wrote $CASK_FILE for $VERSION"
