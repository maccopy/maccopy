const RELEASE_TAG_PATTERN = /^v(\d+\.\d+\.\d+)$/;
const VERSION_PATTERN = /^\d+\.\d+\.\d+$/;
const CHECKSUM_ASSET_NAME = "SHA256SUMS";
const FALLBACK_VERSION = "2.0.0";

type ReleaseAsset = { name?: unknown };
type ReleasePayload = { tag_name?: unknown; assets?: unknown };

export function versionFromBuild(value: string | undefined): string {
  return value && VERSION_PATTERN.test(value) ? value : FALLBACK_VERSION;
}

export const BUILD_VERSION = versionFromBuild(process.env.NEXT_PUBLIC_RELEASE_VERSION);

export function verifiedVersionFromRelease(release: ReleasePayload | null): string | null {
  if (!release || typeof release.tag_name !== "string") return null;
  const match = RELEASE_TAG_PATTERN.exec(release.tag_name);
  if (!match) return null;
  const assets = Array.isArray(release.assets) ? (release.assets as ReleaseAsset[]) : [];
  const hasChecksums = assets.some((asset) => asset?.name === CHECKSUM_ASSET_NAME);
  return hasChecksums ? match[1] : null;
}
