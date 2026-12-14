import AppKit
import SwiftUI

@MainActor
final class SetupWizardWindowController {
    private let preferences: PreferencesManager
    private var window: NSWindow?

    static let contentSize = NSSize(width: 560, height: 440)

    init(preferences: PreferencesManager) {
        self.preferences = preferences
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        window.appearance = preferences.theme.nsAppearance
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: Self.contentSize),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Maccopy Setup"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(
            rootView: SetupWizardView(dismiss: { [weak window] in window?.close() })
                .environmentObject(preferences)
        )
        window.center()
        return window
    }
}
