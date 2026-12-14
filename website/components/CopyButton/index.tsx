"use client";

import { useEffect, useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import * as styles from "./styles";

type CopyState = "idle" | "copied" | "failed";

const FEEDBACK_DURATION_MS = 2000;
const NO_BREAK_SPACE = " ";
const MESSAGES: Record<Exclude<CopyState, "idle">, string> = { copied: "Copied", failed: "Copy failed" };

let lastAnnouncement = "";

function distinctAnnouncement(message: string): string {
  const announcement = message === lastAnnouncement ? `${message}${NO_BREAK_SPACE}` : message;
  lastAnnouncement = announcement;
  return announcement;
}

type CopyButtonProps = {
  text: string;
  label: string;
};

export function CopyButton({ text, label }: CopyButtonProps) {
  const [state, setState] = useState<CopyState>("idle");
  const [announcement, setAnnouncement] = useState("");
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);

  useEffect(() => () => clearTimeout(timer.current), []);

  const showFeedback = (next: Exclude<CopyState, "idle">) => {
    clearTimeout(timer.current);
    setState(next);
    setAnnouncement(distinctAnnouncement(MESSAGES[next]));
    timer.current = setTimeout(() => {
      setState("idle");
      setAnnouncement("");
    }, FEEDBACK_DURATION_MS);
  };

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(text);
      showFeedback("copied");
    } catch {
      showFeedback("failed");
    }
  };

  const iconName = state === "copied" ? "check" : state === "failed" ? "alert" : "copy";

  return (
    <span className={styles.wrapper}>
      <button type="button" className={styles.button} aria-label={label} onClick={copy} data-state={state}>
        <Icon name={iconName} />
        <span aria-hidden="true">Copy</span>
      </button>
      <span role="status" className={`${styles.status} ${state === "idle" ? styles.statusHidden : styles.statusVisible}`}>
        {announcement}
      </span>
    </span>
  );
}
