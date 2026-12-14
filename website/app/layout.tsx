import type { Metadata } from "next";
import { JetBrains_Mono, Schibsted_Grotesk } from "next/font/google";
import type { ReactNode } from "react";
import "./globals.css";

const displayFont = Schibsted_Grotesk({ subsets: ["latin"], variable: "--font-display", display: "swap" });
const codeFont = JetBrains_Mono({ subsets: ["latin"], variable: "--font-code", display: "swap" });

const DESCRIPTION =
  "Clipboard history in the macOS menu bar. Press ⌘⇧V, pick what you copied earlier, and paste it. Skips passwords, asks before updating, free and open source.";

export const metadata: Metadata = {
  title: "Maccopy, clipboard history for macOS",
  description: DESCRIPTION,
  openGraph: {
    title: "Maccopy",
    description: DESCRIPTION,
    type: "website",
  },
};

const COLOR_SCHEME_SCRIPT = `try{var s=localStorage.getItem("color-scheme");if(s==="light"||s==="dark")document.querySelector('meta[name="color-scheme"]').content=s}catch(e){}`;

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en" className={`${displayFont.variable} ${codeFont.variable}`}>
      <head>
        <meta name="color-scheme" content="light dark" suppressHydrationWarning />
        <script dangerouslySetInnerHTML={{ __html: COLOR_SCHEME_SCRIPT }} />
      </head>
      <body>{children}</body>
    </html>
  );
}
