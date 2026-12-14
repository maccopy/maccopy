import type { ReactNode } from "react";
import { base, sizes } from "./styles";

export type IconName =
  | "copy"
  | "check"
  | "alert"
  | "download"
  | "sun"
  | "moon"
  | "link"
  | "text"
  | "code"
  | "image"
  | "file"
  | "pin"
  | "lock"
  | "keyboard"
  | "cursor"
  | "search"
  | "shield"
  | "update"
  | "logo";

const strokePaths: Record<Exclude<IconName, "logo">, ReactNode> = {
  copy: (
    <>
      <rect x="9" y="9" width="12" height="12" rx="2" />
      <path d="M5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1" />
    </>
  ),
  check: <path d="M20 6 9 17l-5-5" />,
  alert: (
    <>
      <path d="M12 3 2 20h20L12 3Z" />
      <path d="M12 10v4M12 17h.01" />
    </>
  ),
  download: <path d="M12 3v12m-5-5 5 5 5-5M4 20h16" />,
  sun: (
    <>
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" />
    </>
  ),
  moon: <path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5Z" />,
  link: (
    <>
      <path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1" />
      <path d="M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1" />
    </>
  ),
  text: <path d="M4 6h16M4 12h16M4 18h10" />,
  code: <path d="m8 8-4 4 4 4M16 8l4 4-4 4M13.5 5l-3 14" />,
  image: (
    <>
      <rect x="3" y="4" width="18" height="16" rx="2" />
      <circle cx="9" cy="10" r="1.5" />
      <path d="m21 16-5-5-9 9" />
    </>
  ),
  file: (
    <>
      <path d="M14 3H6a1 1 0 0 0-1 1v16a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V8l-5-5Z" />
      <path d="M14 3v5h5" />
    </>
  ),
  pin: <path d="M9 4h6l-1 6 3 3H7l3-3-1-6ZM12 13v7" />,
  lock: (
    <>
      <rect x="5" y="11" width="14" height="10" rx="2" />
      <path d="M8 11V8a4 4 0 0 1 8 0v3" />
    </>
  ),
  keyboard: (
    <>
      <rect x="2" y="6" width="20" height="12" rx="2" />
      <path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10" />
    </>
  ),
  cursor: <path d="m5 3 14 7-6 2-2 6L5 3Z" />,
  search: (
    <>
      <circle cx="11" cy="11" r="7" />
      <path d="m20 20-4-4" />
    </>
  ),
  shield: <path d="M12 3 4 6v6c0 5 3.5 8 8 9 4.5-1 8-4 8-9V6l-8-3Z" />,
  update: (
    <>
      <path d="M20 11a8 8 0 0 0-14.3-4.9L4 8" />
      <path d="M4 3v5h5" />
      <path d="M4 13a8 8 0 0 0 14.3 4.9L20 16" />
      <path d="M20 21v-5h-5" />
    </>
  ),
};

type IconProps = {
  name: IconName;
  size?: keyof typeof sizes;
  label?: string;
  className?: string;
};

export function Icon({ name, size = "sm", label, className = "" }: IconProps) {
  const accessibility = label ? { role: "img", "aria-label": label } : { "aria-hidden": true as const };
  const classes = `${base} ${sizes[size]} ${className}`;

  if (name === "logo") {
    return (
      <svg viewBox="0 0 100 110" fill="currentColor" className={classes} {...accessibility}>
        <rect x="35" y="44" width="44" height="54" rx="10" opacity="0.4" />
        <rect x="22" y="36" width="44" height="54" rx="10" />
        <path d="M44 36c0-10 6-20 13-24 2 8-2 18-12 23-.5.5-1 1-1 1Z" />
      </svg>
    );
  }

  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.75}
      strokeLinecap="round"
      strokeLinejoin="round"
      className={classes}
      {...accessibility}
    >
      {strokePaths[name]}
    </svg>
  );
}
