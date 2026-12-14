"use client";

import { useEffect, useState } from "react";
import { BUILD_VERSION, verifiedVersionFromRelease } from "./release";
import { LATEST_RELEASE_API_URL } from "./site";

let latestVersionRequest: Promise<string | null> | undefined;

function requestLatestVersion(): Promise<string | null> {
  latestVersionRequest ??= fetch(LATEST_RELEASE_API_URL, { headers: { Accept: "application/vnd.github+json" } })
    .then((response) => (response.ok ? response.json() : null))
    .then(verifiedVersionFromRelease)
    .catch(() => null);
  return latestVersionRequest;
}

export function useLatestVersion(): string {
  const [version, setVersion] = useState(BUILD_VERSION);

  useEffect(() => {
    let active = true;
    requestLatestVersion().then((latest) => {
      if (active && latest) setVersion(latest);
    });
    return () => {
      active = false;
    };
  }, []);

  return version;
}
