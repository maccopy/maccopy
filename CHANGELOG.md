# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.0.0] - 2026-12-14

Security and privacy pass, signed updates through Sparkle, a redesigned app and a new website. This is a major release: several appearance settings were removed and preferences are migrated on first launch.

### Upgrading from 1.2.0

This time the update is manual: the 1.2.0 updater shows the update banner and opens the release page, but it does not install 2.0.0.

1. Quit Maccopy.
2. If you keep a copy of `Maccopy.app` outside `/Applications`, delete it first. Otherwise the installer may update that copy instead.
3. Download `Maccopy-2.0.0.pkg` (or the `.dmg`) from the release page and install it. Your history is kept.

The build is ad-hoc signed, so macOS may ask for the Accessibility and Input Monitoring permissions again. From 2.0.0 on, updates are installed by Sparkle.

### Security

- Updates now use Sparkle 2 with EdDSA-signed archives and a signed appcast. The homemade updater (unsigned zip download, shell swap script, quarantine stripping, silent install) is removed, and updates install only after you confirm. Updates stay disabled until the maintainer configures the public key.
- The installer verifies the release package against the published SHA256SUMS before installing and no longer strips quarantine attributes.
- Clipboard items marked concealed, transient or auto-generated (`org.nspasteboard.*`) and 1Password items are never saved.
- Copies made while an excluded app is frontmost are ignored. Defaults cover 1Password, Bitwarden, Keychain Access and Passwords; the list is editable in Preferences → Privacy.
- Link previews are off by default. When enabled they only fetch public https URLs without credentials, query strings, token-like fragments, non-default ports, IP literals or private host names. Resolved addresses and redirects are checked, downloads are limited to 256 KB (64 KB for icons) with a 4 second timeout, and no cookies are sent.
- Favicons come from the copied site itself instead of Google's favicon service.
- History, images and the iCloud copy are written with 0600 permissions in 0700 folders, including files that already existed.
- Image cleanup never follows symbolic links: the images folder is opened from Application Support without following links, and only regular files with Maccopy's own image names are removed. Symlinked storage folders are refused.
- Turning off iCloud sync cancels any iCloud write still waiting in the queue, including one scheduled just before the switch, without deleting copies already in iCloud Drive.

### Added

- Preferences → Privacy section to manage excluded apps.
- "Show link previews" setting.
- "Check for Updates…" in the status menu and Preferences.
- Copied images keep their original format and resolution; pasting returns the original, while the list uses a 500 px thumbnail.
- The iCloud sync toggle warns that history is stored unencrypted in iCloud Drive and asks for confirmation.
- New website with an updated install guide.

### Changed

- Redesigned popover: fixed 400 × 540 size, 36 pt rows, Pinned and Recent sections, and a contextual action bar (Return to paste, ⌘P to pin, Delete to remove) with a gear menu for Settings and Clear History.
- Theme and accent color follow the system by default; a single text size setting scales the popover.
- Settings are split into General, Appearance, Privacy and Updates tabs.
- The Setup Wizard has three steps, with both permissions on one screen.
- VoiceOver reads each row as one element with its type, content, age, pin state and shortcut, and offers Paste, Pin and Delete actions.
- Images referenced by a damaged history backup (`history.corrupt-*.json`) are kept on later launches, so the backup can still be recovered with its images.
- Search filters the full history whenever the query changes, so matches that depend on Unicode case folding (for example "ß" and "ss") are no longer missed while typing.
- History is saved by a serial, debounced writer with atomic writes, so an older snapshot can no longer overwrite a newer one, and pending writes are flushed on quit.
- Identical images are stored once and deduplicated by content hash.
- Search and pinned-first sorting are memoized, and trimming history is a single pass.
- Releases are published only by the tag-driven CI workflow, with SHA256SUMS and an automatic Homebrew cask bump when configured.
- The app archive is a `.tar.gz` instead of a `.zip`, so the 1.2.0 updater sends users to the release page instead of trying an install that fails.

### Removed

- Appearance settings for popover width and height, corner radius, overlay opacity, search bar style, selection stripe, font family and accent color. Existing values are cleaned up on first launch; an explicit Light or Dark theme is kept.

### Fixed

- With more than one display, the history window opens on the screen that has the pointer, under the menu bar icon or at the top of that screen, instead of drifting to a screen edge when the menu bar is hidden or on another display.
- A history.json that cannot be decoded is backed up with a timestamp instead of being overwritten; if the backup fails, the app stops saving for that session.
- Image write failures are reported instead of silently dropping the item.
- Orphaned image files are removed on launch and when items are deleted, trimmed or cleared.
- The Homebrew cask is generated against the versioned `.tar.gz` archive of the release.

## [1.2.0] - 2026-05-17

### Added

- Deep UI customization options.
- Status bar icon customization options.
