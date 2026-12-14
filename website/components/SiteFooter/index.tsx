"use client";

import { Icon } from "@/components/Icon";
import { ISSUES_URL, RELEASES_URL, REPOSITORY_URL } from "@/lib/site";
import { useLatestVersion } from "@/lib/useLatestVersion";
import * as styles from "./styles";

export function SiteFooter() {
  const version = useLatestVersion();

  return (
    <footer className={styles.footer}>
      <div className={styles.inner}>
        <p className={styles.credit}>
          <Icon name="logo" />
          Maccopy {version}, MIT license
        </p>
        <nav className={styles.links} aria-label="Project">
          <a className={styles.link} href={REPOSITORY_URL}>Source</a>
          <a className={styles.link} href={RELEASES_URL}>Releases</a>
          <a className={styles.link} href={ISSUES_URL}>Report a problem</a>
        </nav>
      </div>
    </footer>
  );
}
