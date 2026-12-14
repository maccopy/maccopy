import AppKit
import MaccopyCore
import SwiftUI

@MainActor
final class PopoverController: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private let anchorWindow = PopoverController.makeAnchorWindow()
    private let store: ClipboardStore
    private let preferences: PreferencesManager
    private var clickMonitor: Any?

    init(store: ClipboardStore, preferences: PreferencesManager, openSettings: @escaping () -> Void) {
        self.store = store
        self.preferences = preferences
        super.init()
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
        popover.delegate = self
    }

    var isShown: Bool { popover.isShown }

    func show(from button: NSStatusBarButton, trigger: PopoverTrigger) {
        guard let anchorView = placeAnchor(for: button, trigger: trigger) else { return }
        store.searchQuery = ""
        popover.show(relativeTo: anchorView.bounds, of: anchorView, preferredEdge: .minY)
        DispatchQueue.main.async { self.configurePopoverWindow() }
        clickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            Task { @MainActor in self?.close() }
        }
    }

    func popoverDidClose(_ notification: Notification) {
        guard !popover.isShown else { return }
        anchorWindow.orderOut(nil)
    }

    private static func makeAnchorWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1, height: 1),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .statusBar
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        return window
    }

    private func placeAnchor(for button: NSStatusBarButton, trigger: PopoverTrigger) -> NSView? {
        let statusItemFrame = button.window.map { $0.convertToScreen(button.convert(button.bounds, to: nil)) }
        let screens = NSScreen.screens.map { ScreenGeometry(frame: $0.frame, visibleFrame: $0.visibleFrame) }
        guard
            let anchor = PopoverPlacement.anchorPoint(
                trigger: trigger,
                cursor: NSEvent.mouseLocation,
                statusItemFrame: statusItemFrame,
                screens: screens
            ),
            let anchorView = anchorWindow.contentView
        else { return nil }
        anchorWindow.setFrame(NSRect(x: anchor.x - 0.5, y: anchor.y - 1, width: 1, height: 1), display: false)
        anchorView.appearance = button.effectiveAppearance
        anchorWindow.orderFrontRegardless()
        return anchorView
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
