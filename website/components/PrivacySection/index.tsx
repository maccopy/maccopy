import { Icon, type IconName } from "@/components/Icon";
import * as styles from "./styles";

type Entry = { icon: IconName; text: string };

const KEPT: Entry[] = [
  { icon: "text", text: "Text and code, searchable" },
  { icon: "image", text: "Images, at full size" },
  { icon: "file", text: "Files you copy in Finder" },
  { icon: "link", text: "Links, with a title and icon only if you turn link previews on" },
];

const REFUSED: Entry[] = [
  { icon: "lock", text: "Copies from 1Password, Bitwarden, Passwords and Keychain Access" },
  { icon: "shield", text: "Anything an app marks as concealed, temporary or generated" },
  { icon: "cursor", text: "Copies made while an app you exclude is in front" },
  { icon: "search", text: "Usage data: Maccopy has no analytics" },
];

function Column({ title, entries }: { title: string; entries: Entry[] }) {
  return (
    <div>
      <h3 className={styles.columnTitle}>{title}</h3>
      <ul className={styles.list}>
        {entries.map((entry) => (
          <li key={entry.text} className={styles.item}>
            <Icon name={entry.icon} className={styles.itemIcon} />
            {entry.text}
          </li>
        ))}
      </ul>
    </div>
  );
}

export function PrivacySection() {
  return (
    <section id="privacy" className={styles.section}>
      <div className={styles.inner}>
        <div>
          <h2 className={styles.heading}>A history that knows what to forget.</h2>
          <p className={styles.intro}>
            Your history lives on your Mac, in a file only your user account can read. Link previews are off until
            you turn them on, because they contact the site you copied. iCloud sync is off too, and Maccopy warns
            you that iCloud Drive keeps it unencrypted before it starts.
          </p>
        </div>
        <div className={styles.columns}>
          <Column title="Keeps" entries={KEPT} />
          <Column title="Never keeps" entries={REFUSED} />
        </div>
      </div>
    </section>
  );
}
