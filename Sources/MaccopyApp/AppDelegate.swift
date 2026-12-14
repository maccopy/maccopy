import AppKit
import Combine
import MaccopyCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let preferences: PreferencesManager
    private let store: ClipboardStore
    private let monitor: ClipboardMonitor
    private let updater = SoftwareUpdater()
    private lazy var settingsWindow = SettingsWindowController(
        preferences: preferences,
        store: store,
        updater: updater,
        openSetupWizard: { [weak self] in self?.setupWizard.show() }
    )
    private lazy var setupWizard = SetupWizardWindowController(preferences: preferences)
    private lazy var popover = PopoverController(
        store: store,
        preferences: preferences,
        openSettings: { [weak self] in self?.openSettings() }
    )
    private var statusItem: NSStatusItem!
    private var hotkey: HotkeyManager!
    private var subscriptions: Set<AnyCancellable> = []

    override init() {
        let preferences = PreferencesManager()
        let store = ClipboardStore(preferences: preferences)
        self.preferences = preferences
        self.store = store
        monitor = ClipboardMonitor(store: store, preferences: preferences)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        store.onPaste = { [weak self] entry in self?.performPaste(entry) }
        monitor.start()

        hotkey = HotkeyManager(combo: preferences.hotkey) { [weak self] in self?.togglePopover(from: .shortcut) }
        hotkey.register()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if !PermissionRequester.accessibilityGranted {
                PermissionRequester.requestAccessibility()
            }
            if !PermissionRequester.inputMonitoringGranted {
                PermissionRequester.requestInputMonitoring()
            }
        }

        if !preferences.hasCompletedSetup {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                self?.setupWizard.show()
            }
        }

        preferences.applyTheme()
        observePreferences()

        UserDefaults.standard.removeObject(forKey: "pendingChangelog")
        updater.start()
    }

    private func observePreferences() {
        preferences.$statusBarIconStyle
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] style in self?.updateStatusBarIcon(style) }
            .store(in: &subscriptions)
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        updateStatusBarIcon(preferences.statusBarIconStyle)
        button.setAccessibilityLabel("Maccopy")
        button.action = #selector(handleStatusClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.target = self
    }

    private func updateStatusBarIcon(_ style: StatusBarIconStyle) {
        guard let button = statusItem?.button else { return }
        if style == .maccopy {
            button.image = makeMaccopyStatusIcon()
        } else {
            let image = NSImage(systemSymbolName: style.symbolName, accessibilityDescription: "Maccopy")
            image?.isTemplate = true
            button.image = image
        }
        button.appearance = NSAppearance(named: .darkAqua)
    }

    private func makeMaccopyStatusIcon() -> NSImage {
        // Shape bounding box in SVG 100×100 viewBox:
        //   x: 27–67 (w=40), y top-down: 15–66 (h=51)
        // Scale to fill ~14px within 18px, constrained by height (taller than wide).
        // s=0.215 gives h=51*0.215≈11px; ox/oy center the shape.
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let s: CGFloat = 0.215
            let ox: CGFloat = -1.1  // horizontal centering offset
            let oy: CGFloat = -2.0  // vertical centering offset
            let flip: CGFloat = 100

            // Back page (semi-transparent)
            let backPage = NSBezierPath(
                roundedRect: NSRect(
                    x: ox + 35 * s, y: oy + (flip - 40 - 40) * s,
                    width: 32 * s, height: 40 * s),
                xRadius: 5 * s, yRadius: 5 * s)
            NSColor.white.withAlphaComponent(0.5).set()
            backPage.fill()

            // Front page
            let frontPage = NSBezierPath(
                roundedRect: NSRect(
                    x: ox + 27 * s, y: oy + (flip - 34 - 40) * s,
                    width: 32 * s, height: 40 * s),
                xRadius: 5 * s, yRadius: 5 * s)
            NSColor.white.set()
            frontPage.fill()

            // Leaf / tab at top of front page
            let leaf = NSBezierPath()
            leaf.move(to: NSPoint(x: ox + 43 * s, y: oy + (flip - 34) * s))
            leaf.curve(
                to: NSPoint(x: ox + 53 * s, y: oy + (flip - 15) * s),
                controlPoint1: NSPoint(x: ox + 43 * s, y: oy + (flip - 26) * s),
                controlPoint2: NSPoint(x: ox + 47 * s, y: oy + (flip - 18) * s))
            leaf.curve(
                to: NSPoint(x: ox + 43 * s, y: oy + (flip - 34) * s),
                controlPoint1: NSPoint(x: ox + 54 * s, y: oy + (flip - 22) * s),
                controlPoint2: NSPoint(x: ox + 51 * s, y: oy + (flip - 29) * s))
            leaf.close()
            NSColor.white.set()
            leaf.fill()

            return true
        }
        img.isTemplate = false
        return img
    }

    @objc private func handleStatusClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover(from: .statusItem)
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let open = NSMenuItem(
            title: "Open History  (\(preferences.hotkey.displayString))",
            action: #selector(openHistoryFromMenu),
            keyEquivalent: ""
        )
        open.target = self
        menu.addItem(open)
        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettingsAction), keyEquivalent: ",")
        settingsItem.keyEquivalentModifierMask = .command
        settingsItem.target = self
        menu.addItem(settingsItem)

        let wizardItem = NSMenuItem(title: "Setup Wizard…", action: #selector(openWizardAction), keyEquivalent: "")
        wizardItem.target = self
        menu.addItem(wizardItem)

        let updatesItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdatesAction), keyEquivalent: "")
        updatesItem.target = self
        updatesItem.isEnabled = updater.canCheckForUpdates
        updatesItem.toolTip = updater.unavailableMessage
        menu.addItem(updatesItem)
        menu.addItem(.separator())

        let clear = NSMenuItem(title: "Clear History", action: #selector(clearHistoryAction), keyEquivalent: "")
        clear.target = self
        menu.addItem(clear)
        menu.addItem(.separator())

        menu.addItem(NSMenuItem(title: "Quit Maccopy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func openHistoryFromMenu() {
        togglePopover(from: .statusItem)
    }

    private func togglePopover(from trigger: PopoverTrigger) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.close()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(from: button, trigger: trigger)
        }
    }

    @objc private func openSettingsAction() { openSettings() }

    private func openSettings() {
        popover.close()
        settingsWindow.show()
    }

    @objc private func openWizardAction() {
        popover.close()
        setupWizard.show()
    }

    @objc private func checkForUpdatesAction() {
        popover.close()
        updater.checkForUpdates()
    }

    @objc private func clearHistoryAction() {
        store.clear()
    }

    private func performPaste(_ entry: ClipboardEntry) {
        if entry.type == .image {
            Task {
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                if let image = await store.loadPasteImage(for: entry) {
                    let item = NSPasteboardItem()
                    item.setData(image.data, forType: image.type)
                    if image.type != .tiff, let tiff = NSImage(data: image.data)?.tiffRepresentation {
                        item.setData(tiff, forType: .tiff)
                    }
                    pasteboard.writeObjects([item])
                }
                triggerPaste()
            }
            return
        }

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        switch entry.type {
        case .text:
            if let text = entry.text { pasteboard.setString(text, forType: .string) }
        case .file:
            if let url = entry.fileURL { pasteboard.writeObjects([url as NSURL]) }
        case .image:
            break
        }
        triggerPaste()
    }

    private func triggerPaste() {
        popover.close()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            guard
                let source = CGEventSource(stateID: .hidSystemState),
                let down = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true),
                let up = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
            else { return }
            down.flags = .maskCommand
            up.flags = .maskCommand
            down.post(tap: .cghidEventTap)
            up.post(tap: .cghidEventTap)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor.stop()
        hotkey.unregister()
        store.flushPendingWrites()
    }
}
