#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-}"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Usage: $0 <version>   e.g.  $0 1.3.0" >&2
    echo "Builds the release artifacts locally into dist/. Publishing happens only in CI (release.yml) when a v<version> tag is pushed." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
cd "$ROOT_DIR"

BOLD=$'\033[1m'; RESET=$'\033[0m'
GREEN=$'\033[0;32m'; BLUE=$'\033[0;34m'
step() { echo; echo "${BOLD}${BLUE}▶ $*${RESET}"; }
ok()   { echo "  ${GREEN}✓${RESET}  $*"; }

rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

step "Building Maccopy $VERSION"
RELEASE_VERSION="$VERSION" bash Scripts/make_dmg.sh "$DIST_DIR"
cp ".build/Maccopy-$VERSION.pkg" "$DIST_DIR/Maccopy-$VERSION.pkg"
COPYFILE_DISABLE=1 tar --no-xattrs -czf "$DIST_DIR/Maccopy-$VERSION.tar.gz" -C .build/bundle Maccopy.app
ok "Artifacts in $DIST_DIR"

step "Checksums"
(cd "$DIST_DIR" && shasum -a 256 "Maccopy-$VERSION.pkg" "Maccopy-$VERSION.dmg" "Maccopy-$VERSION.tar.gz" > SHA256SUMS)
cat "$DIST_DIR/SHA256SUMS"

echo
echo "${BOLD}Nothing was published.${RESET} To release, push a tag and let CI build, sign and publish:"
echo "  git tag v$VERSION && git push origin v$VERSION"
