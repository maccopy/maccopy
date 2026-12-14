# Maccopy

Native macOS clipboard history — text, images, and files. Lives in the menu bar. Zero dependencies.

Built with **Swift + AppKit + SwiftUI**. Requires macOS 14 Sonoma or later.

## Screenshots

<img width="501" height="282" alt="image" src="https://github.com/user-attachments/assets/7fb21481-5b50-47f9-ac01-df8d8fc0cfc8" />

<img width="500" height="282" alt="image" src="https://github.com/user-attachments/assets/4f094505-ff88-4c07-b5dc-962679239276" />

<img width="501" height="284" alt="image" src="https://github.com/user-attachments/assets/0212f6ae-cde6-4fa8-8f4e-3ca8c1ef9d2b" />

<img width="501" height="282" alt="image" src="https://github.com/user-attachments/assets/d2e6e00d-f52f-41c1-add6-3c763f84e17e" />

---

## Install

### Option A — Homebrew (recommended)

```bash
brew tap maccopy/homebrew-tap
brew install --cask maccopy
```

Updates via `brew upgrade --cask maccopy`.

---

### Option B — Installer package

1. Go to [**Releases**](https://github.com/maccopy/maccopy/releases/latest)
2. Download `Maccopy-x.x.x.dmg`
3. Open the DMG → double-click **Install Maccopy.pkg** → follow the wizard

The installer copies the app to `/Applications` and opens the Setup Wizard automatically. Each release lists SHA256 checksums (`SHA256SUMS`): verify the download with `shasum -a 256 -c SHA256SUMS --ignore-missing`.

> **macOS may warn** "Apple cannot verify the developer." Open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**. One-time step for unsigned apps.

---

### Option C — Install script (downloads pre-built or builds from source)

Download the script, read it, then run it:

```bash
curl -fsSLo install.sh https://raw.githubusercontent.com/maccopy/maccopy/main/install.sh
less install.sh
bash install.sh
```

The script downloads the latest `.pkg` plus `SHA256SUMS` and refuses to install if the checksum does not match. Pin a version with `MACCOPY_VERSION=1.3.0`, or pin the exact hash you got from a trusted place with `MACCOPY_PKG_SHA256=<sha256>`. Without a release it builds from source at the release tag (requires Xcode Command Line Tools).

---

## Features

| | Feature | Details |
| --- | --- | --- |
| 📋 | **Clipboard history** | Text, images, and files — up to 1000 items |
| 🖼 | **Image thumbnails** | Inline previews + expanded preview pane |
| 📁 | **File tracking** | File name, extension badge, and size |
| 🔗 | **Link previews** | Favicon + page title for copied URLs |
| 📌 | **Pin / favourite** | Pinned items stay at the top permanently |
| ⌨️ | **Keyboard navigation** | Arrow keys, ↵ to paste, ⌘1–9 quick paste |
| 🔍 | **Live search** | Instant filter across all item types |
| 🎨 | **Accent colors** | 9 color themes: Blue, Purple, Indigo, Pink, Orange, Mint, Teal, Green, Red |
| 🌗 | **Appearance** | System / Light / Dark theme, glass/blur toggle, overlay opacity, row density |
| 🖱 | **Right-click menu** | Context menu on every row: Paste, Copy, Pin, Delete |
| 🔔 | **Auto-updates** | Sparkle 2 with EdDSA-signed archives and appcast; installs only after you confirm |
| ☁️ | **iCloud sync** | Syncs text history to iCloud Drive |
| ⚙️ | **Preferences** | Hotkey, history limit, appearance, update settings |
| 🧙 | **Setup Wizard** | 5-step onboarding for permissions and first-time config |

---

## Usage

| Action | How |
| --- | --- |
| Open history | **⌘⇧V** from any app, or click the menu bar icon |
| Navigate list | **↑ / ↓** arrow keys |
| Paste item | **↵ Enter** (selected) or **double-click** any row |
| Quick paste | **⌘1** through **⌘9** — pastes first 9 items instantly |
| Search | Type in the search bar — filters all types live |
| Pin item | Hover → pin button, or right-click → Pin |
| Delete item | Hover → trash button, or right-click → Delete |
| Preview item | Select any item — preview pane expands below the list |
| Clear all | Footer → **Clear** (asks for confirmation) |
| Preferences | Footer → **Preferences**, or right-click icon → Preferences… |
| Quit | Right-click icon → Quit |

---

## Preferences

Open via footer → **Preferences** or right-click the menu bar icon → **Preferences…**

| Setting | Description |
| --- | --- |
| **Global Hotkey** | Change via Setup Wizard |
| **Maximum items** | 10–1000 (default 50) |
| **Theme** | System / Light / Dark |
| **Row density** | Compact / Comfortable / Spacious |
| **Popover width** | 360–600 px |
| **Glass / blur effect** | NSVisualEffect material background |
| **Overlay opacity** | 40–100% |
| **Accent color** | 9 color choices |
| **Show type icon** | Icon badge per item type |
| **Show timestamps** | Relative time on each row |
| **Show character count** | Char count / domain for URLs |
| **Launch at login** | LaunchAgent toggle |
| **iCloud sync** | Writes text history to iCloud Drive |
| **Auto-check updates** | Sparkle checks the signed appcast once per day (asks for permission first) |

---

## Permissions

Two are needed for full functionality. The Setup Wizard requests both on first launch.

| Permission | Used for |
| --- | --- |
| **Accessibility** | Simulate ⌘V to paste into the active app |
| **Input Monitoring** | Detect the global hotkey ⌘⇧V |

Grant via **System Settings → Privacy & Security** if the wizard dialogs are dismissed.

---

## Uninstall

```bash
bash uninstall.sh
```

Or via Homebrew:

```bash
brew uninstall --cask maccopy
```

Or one-liner:

```bash
curl -fsSL https://raw.githubusercontent.com/maccopy/maccopy/main/uninstall.sh | bash
```

---

## Build from source

```bash
git clone https://github.com/maccopy/maccopy.git
cd maccopy
bash install.sh          # full install
# or
./run.sh                 # quick dev run (no .app bundle)
```

Build a release DMG:

```bash
RELEASE_VERSION=1.1.1 bash Scripts/make_dmg.sh
```

Build all release artifacts locally (nothing is published):

```bash
bash Scripts/make_release.sh 1.3.0
```

This writes the `.pkg`, `.dmg`, `.zip` and `SHA256SUMS` to `dist/`.

---

## Requirements

- macOS 14 Sonoma or later
- **Homebrew / DMG install:** no additional requirements
- **Build from source:** Xcode Command Line Tools (`xcode-select --install`)

---

## Releasing a new version

Releases are published only by CI (`.github/workflows/release.yml`):

```bash
git tag v1.3.0
git push origin v1.3.0
```

The workflow stamps the version from the tag into `Info.plist`, builds the `.pkg`, `.dmg` and `.zip`, signs the Sparkle update and appcast, publishes `SHA256SUMS` with the release and, when the `HOMEBREW_TAP_TOKEN` secret is set, bumps `Casks/maccopy.rb` in [maccopy/homebrew-tap](https://github.com/maccopy/homebrew-tap). Without the token, run `Scripts/update_homebrew_cask.sh <version> <zip-sha256> <tap>/Casks/maccopy.rb` and push the tap by hand.

---

## Project structure

```text
clipboard-manager/
├── Package.swift
├── Sources/Maccopy/
│   ├── main.swift                  entry point
│   ├── AppDelegate.swift           status bar, popover, paste, TCC permissions
│   ├── ClipboardEntry.swift        model — text / image / file, pin flag, Codable
│   ├── ClipboardStore.swift        history — add, delete, pin, trim, iCloud sync
│   ├── ClipboardMonitor.swift      NSPasteboard polling
│   ├── HotkeyManager.swift         Carbon RegisterEventHotKey
│   ├── PreferencesManager.swift    UserDefaults-backed settings + AccentColorTheme
│   ├── PermissionRequester.swift   Accessibility + Input Monitoring TCC
│   ├── PopoverController.swift     NSPopover lifecycle + window transparency
│   ├── SoftwareUpdater.swift       Sparkle 2 wrapper — consent-based, EdDSA-verified updates
│   ├── ContentView.swift           SwiftUI root — search, list, preview
│   ├── ClipboardRowView.swift      row — preview, thumbnail, action buttons, context menu
│   ├── LinkPreviewFetcher.swift    async URL metadata + favicon fetcher
│   ├── SetupWizardView.swift       5-step onboarding
│   ├── PreferencesView.swift       preferences window — appearance, updates, permissions
│   └── Extensions.swift            NSImage resize + PNG export
├── Scripts/
│   ├── make_icon.swift             CoreGraphics icon renderer → AppIcon.icns
│   ├── make_dmg.sh                 builds .app + .pkg + DMG
│   ├── make_appcast.sh             CI: signs the Sparkle update and appcast
│   ├── update_homebrew_cask.sh     CI: writes the cask for maccopy/homebrew-tap
│   └── make_release.sh             local build of all artifacts + SHA256SUMS (no publish)
├── install.sh                      downloads pre-built or builds from source
├── uninstall.sh
└── run.sh
```

---

## How it works

```text
NSPasteboard  (polled every 500 ms)
      │
ClipboardMonitor.poll()
      ├── file URLs  → ClipboardStore.addFile(_:)
      ├── NSImage    → ClipboardStore.addImage(_:)  saves PNG thumbnail
      └── String     → ClipboardStore.addText(_:)
                              │
                        JSON + images/ saved to
                        ~/Library/Application Support/Maccopy/
                              │ (if iCloud sync on)
                        ~/iCloud Drive/Maccopy/history.json

User picks an item → ↵ Enter / double-click / ⌘1-9
      │
AppDelegate.performPaste(_:)
      ├── NSPasteboard.clearContents()
      ├── write text / image / URL back to pasteboard
      ├── popover.close()   ← previous app regains focus
      └── 150 ms later: CGEvent(V, .maskCommand) → cghidEventTap

Update check (Sparkle 2, once per day after the user opts in, or "Check for Updates…")
      │
SoftwareUpdater (SPUStandardUpdaterController)
      ├── fetches releases/latest/download/appcast.xml (HTTPS, EdDSA-signed feed)
      ├── shows the update dialog — nothing installs without the user's confirmation
      └── downloads the ZIP, verifies its EdDSA signature against SUPublicEDKey,
          then Sparkle's installer replaces the .app and relaunches
Builds without SUPublicEDKey (source builds, placeholder key) keep updates disabled.
```
