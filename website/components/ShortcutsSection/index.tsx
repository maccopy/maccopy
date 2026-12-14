import * as styles from "./styles";

const SHORTCUTS: { keys: string[]; action: string }[] = [
  { keys: ["⌘", "⇧", "V"], action: "Open Maccopy from any app" },
  { keys: ["↑", "↓"], action: "Move through the list" },
  { keys: ["↩"], action: "Paste the selected item" },
  { keys: ["⌘", "1–9"], action: "Paste one of the first nine items directly" },
  { keys: ["⎋"], action: "Clear the search, then close" },
];

export function ShortcutsSection() {
  return (
    <section id="shortcuts" className={styles.section}>
      <h2 className={styles.heading}>Built to stay on the keyboard.</h2>
      <table className={styles.table}>
        <caption className={styles.caption}>Keyboard shortcuts</caption>
        <tbody>
          {SHORTCUTS.map(({ keys, action }) => (
            <tr key={action}>
              <th scope="row" className={styles.keyCell}>
                <span className={styles.keyGroup}>
                  {keys.map((key) => (
                    <kbd key={key} className={styles.key}>
                      {key}
                    </kbd>
                  ))}
                </span>
              </th>
              <td className={styles.cell}>{action}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p className={styles.note}>
        Pin, copy and delete from a row&apos;s right-click menu. Pinned items stay at the top. You can change ⌘⇧V in
        the setup wizard.
      </p>
    </section>
  );
}
