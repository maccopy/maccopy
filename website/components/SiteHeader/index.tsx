"use client";

import { Icon } from "@/components/Icon";
import { ThemeToggle } from "@/components/ThemeToggle";
import { REPOSITORY_URL, releaseTagUrl } from "@/lib/site";
import { useLatestVersion } from "@/lib/useLatestVersion";
import * as styles from "./styles";

export function SiteHeader() {
  const version = useLatestVersion();

  return (
    <header className={styles.bar}>
      <div className={styles.inner}>
        <a href="#top" className={styles.brand}>
          <Icon name="logo" size="lg" />
          Maccopy
        </a>
        <nav className={styles.nav} aria-label="Sections">
          <a className={styles.navLink} href="#privacy">Privacy</a>
          <a className={styles.navLink} href="#shortcuts">Shortcuts</a>
          <a className={styles.navLink} href="#updates">Updates</a>
          <a className={styles.navLink} href="#install">Install</a>
          <a className={styles.navLink} href={REPOSITORY_URL}>Source</a>
        </nav>
        <div className={styles.actions}>
          <ThemeToggle />
          <a className={styles.download} href={releaseTagUrl(version)}>
            <Icon name="download" />
            Download {version}
          </a>
        </div>
      </div>
    </header>
  );
}
