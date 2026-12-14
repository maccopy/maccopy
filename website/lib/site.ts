export const REPOSITORY_URL = "https://github.com/maccopy/maccopy";
export const RELEASES_URL = `${REPOSITORY_URL}/releases/latest`;
export const ISSUES_URL = `${REPOSITORY_URL}/issues`;
export const LATEST_RELEASE_API_URL = "https://api.github.com/repos/maccopy/maccopy/releases/latest";

export const HOMEBREW_COMMANDS = ["brew tap maccopy/homebrew-tap", "brew install --cask maccopy"];

export function releaseTagUrl(version: string): string {
  return `${REPOSITORY_URL}/releases/tag/v${version}`;
}

export function checksumCommands(version: string): string[] {
  return [
    "cd ~/Downloads",
    `curl -fsSLO ${REPOSITORY_URL}/releases/download/v${version}/SHA256SUMS`,
    "shasum -a 256 -c SHA256SUMS --ignore-missing",
  ];
}

export function installScriptCommands(version: string): string[] {
  return [
    `curl -fsSLo install.sh https://raw.githubusercontent.com/maccopy/maccopy/v${version}/install.sh`,
    "less install.sh",
    `MACCOPY_VERSION=${version} bash install.sh`,
  ];
}
