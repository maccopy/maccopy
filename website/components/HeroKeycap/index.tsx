import { CommandBlock } from "@/components/CommandBlock";
import { PopoverDemo } from "@/components/PopoverDemo";
import { HOMEBREW_COMMANDS } from "@/lib/site";
import * as styles from "./styles";

const KEYS = [
  { glyph: "⌘", active: false },
  { glyph: "⇧", active: false },
  { glyph: "V", active: true },
];

export function HeroKeycap() {
  return (
    <section id="top" className={styles.section}>
      <p className={styles.keys}>
        {KEYS.map((key) => (
          <kbd key={key.glyph} aria-hidden="true" className={`${styles.key} ${key.active ? styles.keyActive : styles.keyIdle}`}>
            {key.glyph}
          </kbd>
        ))}
        <span className={styles.visuallyHidden}>Command Shift V</span>
      </p>
      <h1 className={styles.headline}>The paste you meant, not just the last one.</h1>
      <div className={styles.row}>
        <div>
          <p className={styles.lede}>
            Maccopy keeps what you copy in the menu bar: text, links, images and files. Press ⌘⇧V in any app, pick
            an item, and it pastes where you were typing.
          </p>
          <div className={styles.install}>
            <CommandBlock caption="Install with Homebrew" commands={HOMEBREW_COMMANDS} />
            <a className={styles.moreLink} href="#install">
              Other ways to install
            </a>
          </div>
        </div>
        <PopoverDemo />
      </div>
    </section>
  );
}
