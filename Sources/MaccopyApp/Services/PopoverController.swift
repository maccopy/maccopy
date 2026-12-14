import AppKit
import MaccopyCore
import SwiftUI

@MainActor
final class PopoverController {
    private let popover = NSPopover()
    private let store: ClipboardStore
    private let preferences: PreferencesManager
    private var clickMonitor: Any?

    init(store: ClipboardStore, preferences: PreferencesManager, openSettings: @escaping () -> Void) {
        self.store = store
        self.preferences = preferences
        let size = NSSize(width: PopoverMetrics.width, height: PopoverMetrics.height)
        let actions = PopoverActions(close: { [weak self] in self?.close() }, openSettings: openSettings)
        let hostingController = NSHostingController(
            rootView: HistoryPopoverView(actions: actions)
                .environmentObject(store)
                .environmentObject(preferences)
        )
        hostingController.view.frame = NSRect(origin: .zero, size: size)
        popover.contentViewController = hostingController
        popover.contentSize = size
        popover.behavior = .applicationDefined
        popover.animates = true
    }

    var isShown: Bool { popover.isShown }

    func show(relativeTo button: NSStatusBarButton) {
        store.searchQuery = ""
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        DispatchQueue.main.async { self.configurePopoverWindow() }
        clickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            Task { @MainActor in self?.close() }
        }
    }

    private func configurePopoverWindow() {
        guard let window = popover.contentViewController?.view.window else { return }
        window.isOpaque = false
        window.backgroundColor = .clear
        window.appearance = preferences.theme.nsAppearance
        if let effectView = window.contentView?.subviews
            .first(where: { $0 is NSVisualEffectView }) as? NSVisualEffectView
        {
            effectView.isHidden = true
        }
    }

    func close() {
        popover.performClose(nil)
        if let clickMonitor {
            NSEvent.removeMonitor(clickMonitor)
            self.clickMonitor = nil
        }
    }
}
