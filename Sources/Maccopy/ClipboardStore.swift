import AppKit
import Foundation
import MaccopyCore
import os

@MainActor
final class ClipboardStore: ObservableObject {
    static let shared = ClipboardStore()

    @Published private(set) var entries: [ClipboardEntry] = []
    @Published var searchQuery: String = ""

    var filtered: [ClipboardEntry] {
        ClipboardHistory.filtered(entries, matching: searchQuery)
    }

    var onPaste: ((ClipboardEntry) -> Void)?

    nonisolated private static let logger = Logger(subsystem: "com.maccopy.maccopy", category: "persistence")
    private static let iCloudSyncDirectory = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs/Maccopy", isDirectory: true)

    private let supportDirectory: URL
    private let storageURL: URL
    private let imagesDir: URL
    private let iCloudStorageURL = ClipboardStore.iCloudSyncDirectory.appendingPathComponent("history.json")
    private let writer = DebouncedFileWriter(
        delay: .milliseconds(500),
        onError: { url, error in
            ClipboardStore.logger.error(
                "Failed to write \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)"
            )
        }
    )
    private var writeGeneration: UInt64 = 0
    private var localWritesAllowed = true
    private var maxEntries: Int { PreferencesManager.shared.maxHistory }

    private init() {
        let support = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask)[0]
        supportDirectory = support.appendingPathComponent("Maccopy", isDirectory: true)
        storageURL = supportDirectory.appendingPathComponent("history.json")
        imagesDir = supportDirectory.appendingPathComponent("images", isDirectory: true)
        prepareDirectories()
        load()
    }

    // MARK: - Add

    func addText(_ content: String) {
        guard ClipboardHistory.shouldAddText(content, to: entries) else { return }
        entries = ClipboardHistory.removingUnpinnedTextDuplicates(of: content, from: entries)
        let entry = ClipboardEntry.makeText(content)
        insert(entry)
        if entry.isURL && PreferencesManager.shared.linkPreviewsEnabled {
            fetchLinkPreview(for: entry.id, urlString: content)
        }
    }

    func updateLinkPreview(id: UUID, preview: LinkPreview) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].linkPreview = preview
        save()
    }

    private func fetchLinkPreview(for id: UUID, urlString: String) {
        Task {
            guard let preview = await LinkPreviewFetcher.shared.fetch(urlString: urlString) else {
                return
            }
            updateLinkPreview(id: id, preview: preview)
        }
    }

    func addImage(_ image: NSImage) {
        guard let thumb = image.resized(maxDimension: 500),
            let png = thumb.pngData
        else { return }
        let fileName = "\(UUID().uuidString).png"
        do {
            try SecureFileStore.writeAtomically(png, to: imagesDir.appendingPathComponent(fileName))
        } catch {
            Self.logger.error("Failed to save image: \(error.localizedDescription, privacy: .public)")
            return
        }
        insert(.makeImage(fileName: fileName))
    }

    func addFile(_ url: URL) {
        guard !ClipboardHistory.containsFile(url, in: entries) else { return }
        insert(.makeFile(url: url))
    }

    private func insert(_ entry: ClipboardEntry) {
        entries.insert(entry, at: 0)
        trimUnpinned()
        save()
        syncToiCloud()
    }

    private func trimUnpinned() {
        let partition = ClipboardHistory.trimmingUnpinned(entries, maxEntries: maxEntries)
        guard !partition.removed.isEmpty else { return }
        removeImageFiles(of: partition.removed)
        entries = partition.kept
    }

    // MARK: - Actions

    func paste(_ entry: ClipboardEntry) {
        onPaste?(entry)
    }

    func togglePin(_ entry: ClipboardEntry) {
        guard let updated = ClipboardHistory.togglingPin(of: entry.id, in: entries) else { return }
        entries = updated
        save()
    }

    func delete(_ entry: ClipboardEntry) {
        if entry.type == .image, let fn = entry.imageFileName {
            try? FileManager.default.removeItem(at: imagesDir.appendingPathComponent(fn))
        }
        entries.removeAll { $0.id == entry.id }
        save()
        syncToiCloud()
    }

    func clear() {
        let partition = ClipboardHistory.clearingUnpinned(entries)
        removeImageFiles(of: partition.removed)
        entries = partition.kept
        save()
        syncToiCloud()
    }

    // MARK: - Image loading

    func loadImage(for entry: ClipboardEntry) async -> NSImage? {
        guard entry.type == .image, let fn = entry.imageFileName else { return nil }
        let url = imagesDir.appendingPathComponent(fn)
        return await Task.detached(priority: .userInitiated) {
            NSImage(contentsOf: url)
        }.value
    }

    // MARK: - Persistence

    private func prepareDirectories() {
        for directory in [supportDirectory, imagesDir] {
            do {
                try SecureFileStore.ensurePrivateDirectory(directory)
                try SecureFileStore.restrictExistingTree(at: directory)
            } catch {
                Self.logger.error(
                    "Failed to secure \(directory.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)"
                )
            }
        }
        do {
            try SecureFileStore.restrictExistingTree(at: Self.iCloudSyncDirectory)
        } catch {
            Self.logger.error("Failed to secure iCloud copy: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func nextWriteGeneration() -> UInt64 {
        writeGeneration += 1
        return writeGeneration
    }

    private func historySnapshot() -> Data? {
        guard localWritesAllowed else { return nil }
        return try? JSONEncoder().encode(entries)
    }

    private func iCloudSnapshot() -> Data? {
        guard localWritesAllowed, PreferencesManager.shared.iCloudSyncEnabled else { return nil }
        let iCloudRoot = Self.iCloudSyncDirectory.deletingLastPathComponent()
        guard FileManager.default.fileExists(atPath: iCloudRoot.path) else { return nil }
        return try? JSONEncoder().encode(entries.filter { $0.type == .text })
    }

    private func schedule(_ data: Data, to url: URL) {
        let generation = nextWriteGeneration()
        let writer = writer
        Task { await writer.schedule(data, to: url, generation: generation) }
    }

    private func save() {
        guard let data = historySnapshot() else { return }
        schedule(data, to: storageURL)
    }

    func flushPendingWrites(timeout: TimeInterval = 2) {
        var snapshots: [(Data, URL, UInt64)] = []
        if let data = historySnapshot() {
            snapshots.append((data, storageURL, nextWriteGeneration()))
        }
        if let data = iCloudSnapshot() {
            snapshots.append((data, iCloudStorageURL, nextWriteGeneration()))
        }
        let writer = writer
        let finished = DispatchSemaphore(value: 0)
        Task.detached {
            for (data, url, generation) in snapshots {
                await writer.schedule(data, to: url, generation: generation)
            }
            await writer.flush()
            finished.signal()
        }
        _ = finished.wait(timeout: .now() + timeout)
    }

    private func load() {
        let result = HistoryFile.load(from: storageURL)
        entries = result.entries
        localWritesAllowed = result.allowsOverwrite
        switch result {
        case .missing, .loaded:
            break
        case .corrupt(let backup, let decodeError):
            Self.logger.error(
                "history.json could not be decoded (\(decodeError.localizedDescription, privacy: .public)); backed up to \(backup.lastPathComponent, privacy: .public)"
            )
        case .corruptBackupFailed(let decodeError, let backupError):
            Self.logger.fault(
                "history.json could not be decoded (\(decodeError.localizedDescription, privacy: .public)) and the backup failed (\(backupError.localizedDescription, privacy: .public)); history will not be saved this session"
            )
        case .unreadable(let error):
            Self.logger.fault(
                "history.json could not be read (\(error.localizedDescription, privacy: .public)); history will not be saved this session"
            )
        }
    }

    // MARK: - iCloud Drive sync (no entitlements required)

    private func syncToiCloud() {
        guard let data = iCloudSnapshot() else { return }
        schedule(data, to: iCloudStorageURL)
    }

    // MARK: - Helpers

    private func removeImageFiles(of removed: [ClipboardEntry]) {
        for entry in removed where entry.type == .image {
            guard let fileName = entry.imageFileName else { continue }
            try? FileManager.default.removeItem(at: imagesDir.appendingPathComponent(fileName))
        }
    }
}
