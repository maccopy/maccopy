"use client";

import { useEffect } from "react";
import { Icon } from "@/components/Icon";
import * as styles from "./styles";

type Scheme = "light" | "dark";

const STORAGE_KEY = "color-scheme";
const SYSTEM_SCHEMES = "light dark";

const schemeMeta = () => document.querySelector<HTMLMetaElement>('meta[name="color-scheme"]');

const systemScheme = (): Scheme => (matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");

const parseScheme = (value: string | null | undefined): Scheme | null =>
  value === "light" || value === "dark" ? value : null;

function renderedScheme(): Scheme {
  return parseScheme(schemeMeta()?.content) ?? systemScheme();
}

function applyStoredScheme(stored: Scheme | null) {
  const meta = schemeMeta();
  if (meta) meta.content = stored ?? SYSTEM_SCHEMES;
}

function persist(stored: Scheme | null) {
  try {
    if (stored) localStorage.setItem(STORAGE_KEY, stored);
    else localStorage.removeItem(STORAGE_KEY);
  } catch {}
}

export function ThemeToggle() {
  useEffect(() => {
    const syncFromOtherTab = (event: StorageEvent) => {
      if (event.key === STORAGE_KEY) applyStoredScheme(parseScheme(event.newValue));
    };
    window.addEventListener("storage", syncFromOtherTab);
    return () => window.removeEventListener("storage", syncFromOtherTab);
  }, []);

  const toggle = () => {
    const target: Scheme = renderedScheme() === "dark" ? "light" : "dark";
    const stored = target === systemScheme() ? null : target;
    persist(stored);
    applyStoredScheme(stored);
  };

  return (
    <button type="button" className={styles.button} onClick={toggle}>
      <span className={styles.toDark}>
        <Icon name="moon" />
        <span className={styles.visuallyHidden}>Switch to dark theme</span>
      </span>
      <span className={styles.toLight}>
        <Icon name="sun" />
        <span className={styles.visuallyHidden}>Switch to light theme</span>
      </span>
    </button>
  );
}
