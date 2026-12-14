"use client";

import { CommandBlock } from "@/components/CommandBlock";
import { Icon } from "@/components/Icon";
import { HOMEBREW_COMMANDS, checksumCommands, installScriptCommands, releaseTagUrl } from "@/lib/site";
import { useLatestVersion } from "@/lib/useLatestVersion";
import * as styles from "./styles";

export function InstallSection() {
  const version = useLatestVersion();

  return (
    <section id="install" className={styles.section}>
      <div className={styles.inner}>
        <h2 className={styles.heading}>Install</h2>
        <p className={styles.intro}>
          Maccopy runs on macOS 14 Sonoma or later. Every release publishes a SHA256SUMS file, and each method below
          checks the download against it.
        </p>

        <div className={styles.methods}>
          <div className={styles.method}>
            <div>
              <h3 className={styles.methodTitle}>Homebrew</h3>
              <p className={styles.methodText}>Recommended. Homebrew checks the download and handles upgrades.</p>
            </div>
            <CommandBlock caption="Homebrew" commands={HOMEBREW_COMMANDS} />
          </div>

          <div className={styles.method}>
            <div>
              <h3 className={styles.methodTitle}>Disk image</h3>
              <p className={styles.methodText}>
                Download the disk image, check it, then open it and run Install Maccopy.pkg.
              </p>
            </div>
            <div className={styles.stack}>
              <a className={styles.download} href={releaseTagUrl(version)}>
                <Icon name="download" />
                Download Maccopy {version}
              </a>
              <CommandBlock caption="Check the download" commands={checksumCommands(version)} />
            </div>
          </div>

          <div className={styles.method}>
            <div>
              <h3 className={styles.methodTitle}>Install script</h3>
              <p className={styles.methodText}>
                Download the script from the release tag, read it, then run it. It installs that same release and
                stops if the package does not match SHA256SUMS.
              </p>
            </div>
            <CommandBlock caption="Install script" commands={installScriptCommands(version)} />
          </div>
        </div>

        <p className={styles.notice}>
          <Icon name="alert" className={styles.noticeIcon} />
          Maccopy is not notarized by Apple yet. The first time you open it, macOS blocks it: open System Settings,
          Privacy &amp; Security, and click Open Anyway.
        </p>
      </div>
    </section>
  );
}
