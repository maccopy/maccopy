import { Icon, type IconName } from "@/components/Icon";
import * as styles from "./styles";

const FACTS: { icon: IconName; title: string; text: string }[] = [
  {
    icon: "update",
    title: "You decide when to check",
    text: "Maccopy asks before it starts checking for updates, then looks once a day. You can turn it off or check by hand in Preferences.",
  },
  {
    icon: "shield",
    title: "Signed before it is offered",
    text: "Every update is signed with the project's EdDSA key. Maccopy refuses an update whose signature does not match.",
  },
  {
    icon: "check",
    title: "Nothing installs on its own",
    text: "When an update is ready, Maccopy shows the new version and waits for you to confirm. Homebrew users can run brew upgrade --cask maccopy instead.",
  },
];

export function UpdatesSection() {
  return (
    <section id="updates" className={styles.section}>
      <h2 className={styles.heading}>Updates wait for your yes.</h2>
      <ul className={styles.list}>
        {FACTS.map((fact) => (
          <li key={fact.title} className={styles.row}>
            <Icon name={fact.icon} size="md" className={styles.icon} />
            <div>
              <h3 className={styles.title}>{fact.title}</h3>
              <p className={styles.text}>{fact.text}</p>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}
