import { Icon, type IconName } from "@/components/Icon";
import * as styles from "./styles";

const PERMISSIONS: { icon: IconName; title: string; reason: string }[] = [
  { icon: "cursor", title: "Accessibility", reason: "Pastes the item you pick into the app you were using." },
  { icon: "keyboard", title: "Input Monitoring", reason: "Opens Maccopy when you press ⌘⇧V in any app." },
];

export function PermissionsSection() {
  return (
    <section className={styles.section}>
      <h2 className={styles.heading}>Two permissions, and why.</h2>
      <ul className={styles.list}>
        {PERMISSIONS.map((permission) => (
          <li key={permission.title} className={styles.row}>
            <Icon name={permission.icon} size="md" className={styles.icon} />
            <div>
              <h3 className={styles.title}>{permission.title}</h3>
              <p className={styles.text}>{permission.reason}</p>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}
