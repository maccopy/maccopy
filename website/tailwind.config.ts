import type { Config } from "tailwindcss";
import plugin from "tailwindcss/plugin";

const pinnedTo = (scheme: "light" | "dark") => `:has(> head > meta[name="color-scheme"][content="${scheme}"])`;

const colorSchemeVariants = plugin(({ addVariant }) => {
  addVariant("scheme-dark", [
    `@media (prefers-color-scheme: dark) { :root:not(${pinnedTo("light")}) & }`,
    `:root${pinnedTo("dark")} &`,
  ]);
  addVariant("scheme-light", [
    `@media (prefers-color-scheme: light) { :root:not(${pinnedTo("dark")}) & }`,
    `:root${pinnedTo("light")} &`,
  ]);
});

const config: Config = {
  content: ["./app/**/*.{ts,tsx}", "./components/**/*.{ts,tsx}"],
  theme: {
    extend: {
      colors: {
        paper: "var(--paper)",
        "paper-raised": "var(--paper-raised)",
        ink: "var(--ink)",
        graphite: "var(--graphite)",
        rule: "var(--rule)",
        highlight: "var(--highlight)",
        "highlight-ink": "var(--highlight-ink)",
        "highlight-edge": "var(--highlight-edge)",
        select: "var(--select)",
      },
      fontFamily: {
        display: ["var(--font-display)", "system-ui", "sans-serif"],
        code: ["var(--font-code)", "ui-monospace", "monospace"],
        system: ["-apple-system", "BlinkMacSystemFont", '"SF Pro Text"', '"Segoe UI"', "sans-serif"],
      },
    },
  },
  plugins: [colorSchemeVariants],
};

export default config;
