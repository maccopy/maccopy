"use client";

import { type KeyboardEvent, useId, useState } from "react";
import { Icon, type IconName } from "@/components/Icon";
import * as styles from "./styles";

type DemoItem = {
  icon: IconName;
  title: string;
  meta: string;
  pinned?: boolean;
};

const ITEMS: DemoItem[] = [
  { icon: "link", title: "github.com/maccopy/maccopy", meta: "github.com, 40 sec ago", pinned: true },
  { icon: "text", title: "Standup moved to 10:30 on Thursday", meta: "1 day ago", pinned: true },
  { icon: "code", title: "swift test --filter HistoryFilterCacheTests", meta: "1 min ago" },
  { icon: "text", title: "Moved the writes into a serial actor.", meta: "5 min ago" },
  { icon: "image", title: "Image", meta: "PNG, 1600 × 1200, 12 min ago" },
  { icon: "file", title: "Quarterly report.pdf", meta: "PDF, 2.4 MB, 30 min ago" },
];

export function PopoverDemo() {
  const [selected, setSelected] = useState(2);
  const [pastedText, setPastedText] = useState("swift test --filter HistoryFilterCacheTests");
  const listId = useId();

  const paste = (index: number) => {
    setSelected(index);
    setPastedText(ITEMS[index].title);
  };

  const onKeyDown = (event: KeyboardEvent<HTMLUListElement>) => {
    if (event.key === "ArrowDown") setSelected((index) => Math.min(ITEMS.length - 1, index + 1));
    else if (event.key === "ArrowUp") setSelected((index) => Math.max(0, index - 1));
    else if (event.key === "Enter") paste(selected);
    else if (/^[1-6]$/.test(event.key)) paste(Number(event.key) - 1);
    else return;
    event.preventDefault();
  };

  const optionId = (index: number) => `${listId}-option-${index}`;

  const renderRow = (item: DemoItem, index: number) => {
    const isSelected = index === selected;
    return (
      <li
        key={item.title}
        id={optionId(index)}
        role="option"
        aria-selected={isSelected}
        className={`${styles.row} ${isSelected ? styles.rowSelected : ""}`}
        onClick={() => paste(index)}
      >
        <span className={styles.rowGlyph}>
          <Icon name={item.icon} />
        </span>
        <span className={styles.rowText}>
          <span className={styles.rowTitle}>{item.title}</span>
          <span className={`${styles.rowMeta} ${isSelected ? styles.onSelected : styles.muted}`}>{item.meta}</span>
        </span>
        {item.pinned ? <Icon name="pin" className={isSelected ? styles.onSelected : styles.muted} /> : null}
        <span className={`${styles.shortcut} ${isSelected ? styles.onSelected : styles.muted}`} aria-hidden="true">
          ⌘{index + 1}
        </span>
      </li>
    );
  };

  return (
    <div className={styles.stage}>
      <p className={styles.note} aria-live="polite">
        <span className={styles.noteLabel}>Notes</span>
        Run <mark className={styles.pasted}>{pastedText}</mark>
        <span className={styles.caret} aria-hidden="true" />
      </p>
      <div className={styles.popover}>
        <div className={styles.search}>
          <Icon name="search" />
          <span>Search history</span>
        </div>
        <p className={styles.sectionLabel} id={`${listId}-label`}>
          Pinned and recent
        </p>
        <ul
          role="listbox"
          tabIndex={0}
          aria-labelledby={`${listId}-label`}
          aria-activedescendant={optionId(selected)}
          className={styles.list}
          onKeyDown={onKeyDown}
        >
          {ITEMS.map(renderRow)}
        </ul>
        <div className={styles.footer}>
          <span><kbd className={styles.key}>↩</kbd>Paste</span>
          <span><kbd className={styles.key}>⌘1–9</kbd>Quick paste</span>
          <span><kbd className={styles.key}>⎋</kbd>Close</span>
        </div>
      </div>
    </div>
  );
}
