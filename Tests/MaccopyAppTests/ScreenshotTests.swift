import AppKit
import MaccopyCore
import SwiftUI
import XCTest
@testable import MaccopyApp

@MainActor
final class ScreenshotTests: XCTestCase {
    private var outputDirectory: URL?

    override func setUpWithError() throws {
        guard let path = ProcessInfo.processInfo.environment["MACCOPY_SCREENSHOT_DIR"] else {
            throw XCTSkip("Set MACCOPY_SCREENSHOT_DIR to render screenshots")
        }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        outputDirectory = directory
        _ = NSApplication.shared
    }

    func testRenderPopover() throws {
        for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            let environment = try TestEnvironment(configure: Self.screenshotDefaults)
            defer { environment.tearDown() }
            let store = environment.makeStore()
            try Self.fillSampleHistory(store, root: environment.root)

            try renderPopover(store: store, preferences: environment.preferences, appearance: appearance, name: "popover-\(name)")

            environment.preferences.textSize = 18
            try renderPopover(store: store, preferences: environment.preferences, appearance: appearance, name: "popover-large-text-\(name)")
        }
    }

    func testRenderEmptyStates() throws {
        for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            let environment = try TestEnvironment(configure: Self.screenshotDefaults)
            defer { environment.tearDown() }
            let store = environment.makeStore()
            try renderPopover(store: store, preferences: environment.preferences, appearance: appearance, name: "popover-empty-\(name)")

            store.addText("Release checklist")
            store.searchQuery = "invoice"
            try renderPopover(store: store, preferences: environment.preferences, appearance: appearance, name: "popover-no-results-\(name)")
        }
    }

    func testRenderSettingsAndSetup() throws {
        for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            let environment = try TestEnvironment(configure: Self.screenshotDefaults)
            defer { environment.tearDown() }
            let store = environment.makeStore()
            let settings = SettingsWindowController(
                preferences: environment.preferences,
                store: store,
                updater: SoftwareUpdater(),
                openSetupWizard: {}
            )
            let tabs = settings.makeTabViewController()
            tabs.transitionOptions = []
            let window = NSWindow(contentViewController: tabs)
            window.styleMask = [.titled, .closable]
            window.setContentSize(SettingsWindowController.contentSize)
            window.appearance = NSAppearance(named: appearance)
            for (index, tab) in ["general", "appearance", "privacy", "updates"].enumerated() {
                tabs.selectedTabViewItemIndex = index
                if appearance == .darkAqua {
                    window.toolbar?.selectedItemIdentifier = nil
                }
                try capture(window: window, name: "settings-\(tab)-\(name)")
            }

            for step in SetupStep.allCases {
                let wizard = NSWindow(
                    contentRect: NSRect(origin: .zero, size: SetupWizardWindowController.contentSize),
                    styleMask: [.titled, .closable],
                    backing: .buffered,
                    defer: false
                )
                wizard.title = "Maccopy Setup"
                wizard.appearance = NSAppearance(named: appearance)
                wizard.contentView = NSHostingView(
                    rootView: SetupWizardView(dismiss: {}, initialStep: step)
                        .environmentObject(environment.preferences)
                )
                try capture(window: wizard, name: "setup-\(step.rawValue + 1)-\(step.title.lowercased())-\(name)")
            }
        }
    }

    private static func screenshotDefaults(_ defaults: UserDefaults) {
        defaults.set(false, forKey: PreferenceKeys.useGlassEffect)
        defaults.set(true, forKey: "hasCompletedSetup")
        defaults.set(25, forKey: "maxHistory")
    }

    private static func fillSampleHistory(_ store: ClipboardStore, root: URL) throws {
        let report = root.appendingPathComponent("Quarterly report.pdf")
        try Data("%PDF-1.4".utf8).write(to: report)
        store.addFile(report)
        store.addText("#FF7A1A")
        store.addImage(sampleImage(), originalData: nil, originalType: nil)
        store.addText("Meeting moved to Thursday at 3 pm, same room.")
        store.addText("https://developer.apple.com/design/human-interface-guidelines")
        store.addText("git switch -c feature/search && swift test")
        store.addText("Thanks, talk soon!")
        store.addText(
            "func greet(_ name: String) -> String {\n    \"Hello, \\(name)!\"\n}\n\nprint(greet(\"Maccopy\"))"
        )
        for text in ["func greet(_ name: String) -> String {\n    \"Hello, \\(name)!\"\n}\n\nprint(greet(\"Maccopy\"))", "Thanks, talk soon!"] {
            if let entry = store.entries.first(where: { $0.text == text }) {
                store.togglePin(entry)
            }
        }
    }

    private static func sampleImage() -> NSImage {
        NSImage(size: NSSize(width: 320, height: 200), flipped: false) { rect in
            NSGradient(starting: .systemOrange, ending: .systemPink)?.draw(in: rect, angle: 35)
            NSColor.white.withAlphaComponent(0.85).setFill()
            NSBezierPath(ovalIn: NSRect(x: 40, y: 50, width: 90, height: 90)).fill()
            return true
        }
    }

    private func renderPopover(
        store: ClipboardStore,
        preferences: PreferencesManager,
        appearance: NSAppearance.Name,
        name: String
    ) throws {
        let size = NSSize(width: PopoverMetrics.width, height: PopoverMetrics.height)
        let hosting = NSHostingView(
            rootView: HistoryPopoverView(actions: .none)
                .environmentObject(store)
                .environmentObject(preferences)
        )
        hosting.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.appearance = NSAppearance(named: appearance)
        window.contentView = hosting
        try capture(view: hosting, window: window, name: name)
    }

    private func capture(window: NSWindow, name: String) throws {
        guard let frameView = window.contentView?.superview else { return }
        try capture(view: frameView, window: window, name: name)
    }

    private func capture(view: NSView, window: NSWindow, name: String) throws {
        window.setFrameOrigin(NSPoint(x: -10_000, y: -10_000))
        window.orderFrontRegardless()
        settle()
        view.layoutSubtreeIfNeeded()
        settle()
        let scale = 2
        guard
            let bitmap = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(view.bounds.width) * scale,
                pixelsHigh: Int(view.bounds.height) * scale,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            )
        else { return }
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        window.orderOut(nil)
        let data = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        try data.write(to: try XCTUnwrap(outputDirectory).appendingPathComponent("\(name).png"))
    }

    private func settle() {
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
    }
}
