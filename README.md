<p align="center">
  <img src="website/app/icon.svg" width="96" height="96" alt="Maccopy logo">
</p>

<h1 align="center">Maccopy</h1>

<p align="center">Clipboard history for the macOS menu bar: text, images and files, one shortcut away.</p>

Built with Swift, AppKit and SwiftUI. Requires macOS 14 Sonoma or later. History stays on your Mac unless you turn on iCloud sync.

## Screenshots

<p>
  <img src="docs/screenshots/popover-light.png" width="400" alt="History popover in light mode, with pinned and recent items, a code snippet preview and the action bar">
  <img src="docs/screenshots/popover-dark.png" width="400" alt="History popover in dark mode">
</p>

The action bar follows the selected item: <kbd>↩</kbd> pastes, <kbd>⌘P</kbd> pins or unpins, <kbd>⌫</kbd> deletes.

<img src="docs/screenshots/popover-actions-dark.png" width="400" alt="Preview pane and action bar with Paste, Unpin and Delete">

<p>
  <img src="docs/screenshots/settings-appearance-light.png" width="400" alt="Settings, Appearance tab: theme, text size, row density and translucent background">
  <img src="docs/screenshots/settings-privacy-dark.png" width="400" alt="Settings, Privacy tab in dark mode: link previews and excluded apps">
</p>

<img src="docs/screenshots/setup-permissions-light.png" width="560" alt="Setup wizard, permissions step with Accessibility and Input Monitoring">

---

## Install

### Option A: Homebrew

```bash
brew tap maccopy/homebrew-tap
brew install --cask maccopy
```

### Option B: Release download (verify the checksum)

1. Open [**Releases**](https://github.com/maccopy/maccopy/releases/latest).
2. Download `Maccopy-x.y.z.dmg` (or the `.pkg`) and `SHA256SUMS` into the same folder.
3. Verify before opening:

   ```bash
   shasum -a 256 -c SHA256SUMS --ignore-missing
   ```

   Only continue when the line for your file ends in `OK`.
4. Open the DMG, run **Install Maccopy.pkg** and follow the installer. The Setup Wizard opens on first launch.

> macOS may say "Apple cannot verify the developer". Open **System Settings → Privacy & Security** and click **Open Anyway**. This is needed once.

### Option C: Install script

Download the script, read it, then run it:

```bash
curl -fsSLo install.sh https://raw.githubusercontent.com/maccopy/maccopy/main/install.sh
less install.sh
bash install.sh
```

The script downloads the latest `.pkg` and `SHA256SUMS` and refuses to install if the checksum does not match. Pin a version with `MACCOPY_VERSION=2.0.0`, or pin a hash you got from a trusted place with `MACCOPY_PKG_SHA256=<sha256>`. Without a published release it builds from source at the release tag (needs Xcode Command Line Tools).

---

## Updates

Maccopy updates itself with [Sparkle 2](https://sparkle-project.org). The appcast and every update archive are signed with EdDSA, and Sparkle checks the signature against the public key in the app before installing. Nothing installs without your confirmation. Turn automatic checks on or off in **Settings → Updates**, or pick **Check for Updates…** from the menu bar icon's right-click menu.

Builds without a public key (for example, local source builds) keep updates turned off.

---

## Using Maccopy

| Action | How |
| --- | --- |
| Open history | <kbd>⇧⌘V</kbd> from any app, or click the menu bar icon |
| Move the selection | <kbd>↑</kbd> <kbd>↓</kbd> |
| Paste the selection | <kbd>↩</kbd> or double-click a row |
| Quick paste | <kbd>⌘1</kbd> to <kbd>⌘9</kbd> paste the first nine items |
| Pin or unpin | <kbd>⌘P</kbd>, or right-click → Pin |
| Delete | <kbd>⌫</kbd> while the list has focus, or right-click → Delete |
| Search | Start typing. Matches text, link titles and file names |
| Clear search or close | <kbd>Esc</kbd> |
| Settings or clear history | Gear menu in the action bar, or right-click the menu bar icon |

Pinned items stay at the top and survive **Clear History**. Long text, images and files show a preview under the list.

---

## Settings

| Tab | What you can change |
| --- | --- |
| **General** | Open at login, how many items to keep (10–1000, default 50), iCloud sync, clear history, open the Setup Wizard |
| **Appearance** | Theme (System, Light, Dark), text size, row density (Compact, Comfortable), translucent background, what rows show, menu bar icon |
| **Privacy** | Link previews, excluded apps, permission status |
| **Updates** | Automatic checks, current version, check now |

The accent color follows System Settings.

---

## Permissions

The Setup Wizard asks for both on one screen. You can skip and grant them later in **System Settings → Privacy & Security**.

| Permission | Used for |
| --- | --- |
| **Accessibility** | Pasting the item you pick into the app you were using (simulated <kbd>⌘V</kbd>) |
| **Input Monitoring** | The global shortcut <kbd>⇧⌘V</kbd> |

---

## Privacy

- History lives in `~/Library/Application Support/Maccopy/`. Files are written with `0600` permissions inside `0700` folders, so other user accounts cannot read them.
- Items that password managers mark as concealed or transient are never saved. Copies made while an excluded app is in front are ignored. The defaults cover 1Password, Bitwarden, Keychain Access and Passwords, and you can edit the list in **Settings → Privacy**.
- Link previews are off by default. When on, Maccopy fetches only public `https` links without credentials or query strings, with size and time limits and no cookies.
- **iCloud sync is off by default and is not encrypted by Maccopy.** Turning it on copies your text history, including anything sensitive you copy, to `~/iCloud Drive/Maccopy/history.json`. Apple's servers and every device signed in to your iCloud account receive that file. Maccopy asks you to confirm before enabling it.

---

## Uninstall

Download the script, read it, then run it:

```bash
curl -fsSLo uninstall.sh https://raw.githubusercontent.com/maccopy/maccopy/main/uninstall.sh
less uninstall.sh
bash uninstall.sh
```

Or with Homebrew: `brew uninstall --cask maccopy`. The script asks before deleting your history.

---

## Build from source

```bash
git clone https://github.com/maccopy/maccopy.git
cd maccopy
swift build
swift test
./run.sh                 # quick dev run without an .app bundle
```

Build all release artifacts locally (nothing is published):

```bash
bash Scripts/make_release.sh 1.3.0
```

This writes the `.pkg`, `.dmg`, `.tar.gz` and `SHA256SUMS` to `dist/`.

Regenerate the screenshots in this README from the real views with sample data:

```bash
MACCOPY_SCREENSHOT_DIR=/tmp/maccopy-shots swift test --filter ScreenshotTests
```

### Releasing

Releases are published only by CI (`.github/workflows/release.yml`) when a version tag is pushed. The workflow stamps the version into `Info.plist`, builds the `.pkg`, `.dmg` and `.tar.gz`, signs the Sparkle update and appcast, publishes `SHA256SUMS` and, when `HOMEBREW_TAP_TOKEN` is set, bumps the cask in [maccopy/homebrew-tap](https://github.com/maccopy/homebrew-tap).

---

## Project structure

```text
Sources/
├── Maccopy/main.swift          thin executable entry point
├── MaccopyApp/                 AppKit + SwiftUI app (library, testable)
│   ├── AppDelegate.swift       owns preferences, store, monitor, updater; status item; paste
│   ├── Popover/                history popover: search, list, rows, preview, action bar
│   ├── Settings/               General, Appearance, Privacy and Updates tabs
│   ├── Setup/                  three-step setup wizard
│   ├── Preferences/            PreferencesManager and its value types
│   └── Services/               clipboard monitor and store, hotkey, link previews, Sparkle
├── MaccopyCore/                Foundation-only logic: history, file storage, capture policy,
│                               preferences migration, selection, presentation, metrics
└── VerifyUpdateSignature/      release tooling for Sparkle signatures
Tests/
├── MaccopyCoreTests/
└── MaccopyAppTests/            preferences, store and screenshot rendering
Scripts/                        icon, DMG, appcast, release and Homebrew cask scripts
```

---

## License

[MIT](LICENSE)
