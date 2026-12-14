import AppKit
import MaccopyCore

final class ClipboardMonitor {
    private enum CapturedContent {
        case files([URL])
        case image(NSImage, originalData: Data?, originalType: String?)
        case text(String)
    }

    private var timer: Timer?
    private var lastChangeCount: Int = -1

    func start() {
        lastChangeCount = NSPasteboard.general.changeCount
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.poll()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        let pb = NSPasteboard.general
        let changeCount = pb.changeCount
        guard changeCount != lastChangeCount else { return }
        lastChangeCount = changeCount

        let types = pb.types?.map(\.rawValue) ?? []
        let frontmostBundleIdentifier = NSWorkspace.shared.frontmostApplication?.bundleIdentifier

        Task { @MainActor in
            let decision = PreferencesManager.shared.capturePolicy.decide(
                types: types,
                frontmostBundleIdentifier: frontmostBundleIdentifier
            )
            guard decision == .accept,
                pb.changeCount == changeCount,
                let content = Self.readContent(from: pb),
                pb.changeCount == changeCount
            else { return }

            let store = ClipboardStore.shared
            switch content {
            case .files(let urls):
                for url in urls { store.addFile(url) }
            case .image(let image, let originalData, let originalType):
                store.addImage(image, originalData: originalData, originalType: originalType)
            case .text(let text):
                store.addText(text)
            }
        }
    }

    private static func readContent(from pb: NSPasteboard) -> CapturedContent? {
        // File URLs take priority
        if let urls = pb.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL], !urls.isEmpty {
            return .files(urls)
        }

        // Images next
        if let image = NSImage(pasteboard: pb) {
            // Only capture if no string representation (avoid capturing icons from file copy)
            if pb.string(forType: .string) == nil {
                let availableTypes = pb.types?.map(\.rawValue) ?? []
                let originalType = ImageFormat.preferredType(among: availableTypes)
                let originalData = originalType.flatMap { pb.data(forType: NSPasteboard.PasteboardType($0)) }
                return .image(image, originalData: originalData, originalType: originalType)
            }
        }

        // Fall through to text
        if let text = pb.string(forType: .string) {
            return .text(text)
        }
        return nil
    }
}
