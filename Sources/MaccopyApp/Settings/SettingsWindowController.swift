import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
    private let preferences: PreferencesManager
    private let store: ClipboardStore
    private let updater: SoftwareUpdater
    private let openSetupWizard: () -> Void
    private var window: NSWindow?

    static let contentSize = NSSize(width: 520, height: 560)

    init(
        preferences: PreferencesManager,
        store: ClipboardStore,
        updater: SoftwareUpdater,
        openSetupWizard: @escaping () -> Void
    ) {
        self.preferences = preferences
        self.store = store
        self.updater = updater
        self.openSetupWizard = openSetupWizard
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        window.appearance = preferences.theme.nsAppearance
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func makeTabViewController() -> NSTabViewController {
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        tabs.addTabViewItem(tab("General", symbol: "gearshape", GeneralSettingsView(openSetupWizard: openSetupWizard)))
        tabs.addTabViewItem(tab("Appearance", symbol: "paintbrush", AppearanceSettingsView()))
        tabs.addTabViewItem(tab("Privacy", symbol: "hand.raised", PrivacySettingsView()))
        tabs.addTabViewItem(tab("Updates", symbol: "arrow.triangle.2.circlepath", UpdatesSettingsView()))
        return tabs
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: makeTabViewController())
        window.styleMask = [.titled, .closable]
        window.setContentSize(Self.contentSize)
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    private func tab<Content: View>(_ title: String, symbol: String, _ content: Content) -> NSTabViewItem {
        let root = content
            .environmentObject(preferences)
            .environmentObject(store)
            .environmentObject(updater)
            .frame(width: Self.contentSize.width, height: Self.contentSize.height)
        let controller = NSHostingController(rootView: root)
        controller.title = title
        let item = NSTabViewItem(viewController: controller)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        return item
    }
}
