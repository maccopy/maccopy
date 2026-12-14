import AppKit
import Combine
import Foundation
import MaccopyCore
import os

@MainActor
final class ClipboardStore: ObservableObject {

    @Published private(set) var entries: [ClipboardEntry] = [] {
        didSet { entriesRevision += 1 }
    }
    @Published var searchQuery: String = ""
    @Published private(set) var imageSaveWarning: String?

    private var entriesRevision = 0
    private let filterCache = HistoryFilterCache()

    var filtered: [ClipboardEntry] {
        filterCache.filtered(entries, revision: entriesRevision, query: searchQuery)
    }

    var onPaste: ((ClipboardEntry) -> Void)?

    nonisolated private static let logger = Logger(subsystem: "com.maccopy.maccopy", category: "persistence")
    nonisolated static let defaultICloudSyncDirectory = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs/Maccopy", isDirectory: true)
    nonisolated static var defaultSupportDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Maccopy", isDirectory: true)
    }

    private let preferences: PreferencesManager
    private let iCloudSyncDirectory: URL

    private let supportDirectory: URL
    private let storageURL: URL
    private let imagesDir: URL
    private let iCloudStorageURL: URL
    private let writeGate = WriteGate()
    private let writer: DebouncedFileWriter
    private var iCloudPreferenceObserver: AnyCancellable?
    private var backupProtectedImageFileNames: Set<String> = []
    private var writeGeneration: UInt64 = 0
    private var pendingLinkPreviewIDs: Set<UUID> = []
    private var localWritesAllowed = true
    private var maxEntries: Int { preferences.maxHistory }

    init(
        preferences: PreferencesManager,
        supportDirectory: URL = ClipboardStore.defaultSupportDirectory,
        iCloudSyncDirectory: URL = ClipboardStore.defaultICloudSyncDirectory
    ) {
        self.preferences = preferences
        self.supportDirectory = supportDirectory
        self.iCloudSyncDirectory = iCloudSyncDirectory
        iCloudStorageURL = iCloudSyncDirectory.appendingPathComponent("history.json")
        storageURL = supportDirectory.appendingPathComponent("history.json")
        imagesDir = supportDirectory.appendingPathComponent("images", isDirectory: true)
        writer = DebouncedFileWriter(
            delay: .milliseconds(500),
            onError: { url, error in
                ClipboardStore.logger.error(
                    "Failed to write \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)"
                )
            },
            gate: writeGate
        )
        prepareDirectories()
        load()
        iCloudPreferenceObserver = preferences.$iCloudSyncEnabled
            .removeDuplicates()
            .sink { [weak self] enabled in
                guard !enabled else { return }
                if Thread.isMainThread {
                    MainActor.assumeIsolated { self?.revokePendingICloudWrites() }
                } else {
                    Task { @MainActor in self?.revokePendingICloudWrites() }
                }
            }
    }

    private var trustedStorageRoot: URL { supportDirectory.deletingLastPathComponent() }

    private func revokePendingICloudWrites() {
        let through = nextWriteGeneration()
        let url = iCloudStorageURL
        writeGate.revoke(url, through: through)
        let writer = writer
        Task { await writer.revoke(url, through: through) }
    }

    // MARK: - Add

    func addText(_ content: String) {
        guard ClipboardHistory.shouldAddText(content, to: entries) else { return }
        entries = ClipboardHistory.removingUnpinnedTextDuplicates(of: content, from: entries)
        let entry = ClipboardEntry.makeText(content)
        insert(entry)
        if entry.isURL && preferences.linkPreviewsEnabled {
            fetchLinkPreview(for: entry.id, urlString: content)
        }
    }

    func fetchLinkPreviewIfNeeded(for entry: ClipboardEntry) {
        guard preferences.linkPreviewsEnabled, entry.isURL, entry.linkPreview == nil,
            let urlString = entry.text?.trimmingCharacters(in: .whitespacesAndNewlines),
            pendingLinkPreviewIDs.insert(entry.id).inserted
        else { return }
        Task {
            defer { pendingLinkPreviewIDs.remove(entry.id) }
            guard let preview = await LinkPreviewFetcher.shared.fetch(urlString: urlString) else { return }
            updateLinkPreview(id: entry.id, preview: preview)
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

    func addImage(_ image: NSImage, originalData: Data?, originalType: String?) {
        guard let hashSource = originalData ?? image.tiffRepresentation else {
            reportImageSaveFailure("Maccopy could not read the copied image.")
            return
        }
        let hash = ImageStorage.contentHash(of: hashSource)
        guard ClipboardHistory.shouldAddImage(withHash: hash, to: entries) else { return }

        let originalFileName = storeOriginal(originalData, type: originalType, hash: hash)
        let thumbnailFileName = storeThumbnail(of: image, hash: hash)
        let outcome = ImageSaveOutcome.from(
            originalSaved: originalFileName != nil, thumbnailSaved: thumbnailFileName != nil)

        guard outcome.keepsEntry else {
            reportImageSaveFailure("Maccopy could not save the copied image. Check free disk space.")
            return
        }
        if outcome == .thumbnailOnly, let originalData,
            ImageStorage.shouldStoreOriginal(byteCount: originalData.count)
        {
            reportImageSaveFailure("Only a reduced copy of the image was saved; pasting it returns the preview size.")
        }

        let deduplicated = ClipboardHistory.removingUnpinnedImageDuplicates(withHash: hash, from: entries)
        entries = deduplicated.kept
        insert(
            .makeImage(
                thumbnailFileName: thumbnailFileName, originalFileName: originalFileName,
                originalType: originalFileName == nil ? nil : originalType, contentHash: hash))
        removeUnreferencedImageFiles(of: deduplicated.removed)
    }

    func dismissImageSaveWarning() {
        imageSaveWarning = nil
    }

    private func storeOriginal(_ data: Data?, type: String?, hash: String) -> String? {
        guard let data, let type,
            ImageStorage.shouldStoreOriginal(byteCount: data.count),
            let fileName = ImageStorage.originalFileName(forHash: hash, type: type)
        else { return nil }
        return writeImageFile(data, named: fileName) ? fileName : nil
    }

    private func storeThumbnail(of image: NSImage, hash: String) -> String? {
        guard let fileName = ImageStorage.thumbnailFileName(forHash: hash) else { return nil }
        if FileManager.default.fileExists(atPath: imagesDir.appendingPathComponent(fileName).path) {
            return fileName
        }
        guard let thumbnail = image.resized(maxDimension: ImageStorage.thumbnailMaxDimension),
            let png = thumbnail.pngData
        else { return nil }
        return writeImageFile(png, named: fileName) ? fileName : nil
    }

    private func writeImageFile(_ data: Data, named fileName: String) -> Bool {
        let url = imagesDir.appendingPathComponent(fileName)
        if FileManager.default.fileExists(atPath: url.path) { return true }
        do {
            try SecureFileStore.writeAtomically(data, to: url)
            return true
        } catch {
            Self.logger.error(
                "Failed to save image file \(fileName, privacy: .public): \(error.localizedDescription, privacy: .public)"
            )
            return false
        }
    }

    private func reportImageSaveFailure(_ message: String) {
        Self.logger.error("\(message, privacy: .public)")
        imageSaveWarning = message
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
        entries = partition.kept
        removeUnreferencedImageFiles(of: partition.removed)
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
        let removed = entries.filter { $0.id == entry.id }
        entries.removeAll { $0.id == entry.id }
        removeUnreferencedImageFiles(of: removed)
        save()
        syncToiCloud()
    }

    func clear() {
        let partition = ClipboardHistory.clearingUnpinned(entries)
        entries = partition.kept
        removeUnreferencedImageFiles(of: partition.removed)
        save()
        syncToiCloud()
    }

    // MARK: - Image loading

    func loadImage(for entry: ClipboardEntry) async -> NSImage? {
        guard entry.type == .image,
            let fileName = entry.imageFileName ?? entry.originalImageFileName,
            ImageStorage.isSafeFileName(fileName)
        else { return nil }
        let url = imagesDir.appendingPathComponent(fileName)
        return await Task.detached(priority: .userInitiated) {
            NSImage(contentsOf: url)
        }.value
    }

    func loadPasteImage(for entry: ClipboardEntry) async -> (data: Data, type: NSPasteboard.PasteboardType)? {
        guard entry.type == .image else { return nil }
        var candidates: [(String, NSPasteboard.PasteboardType)] = []
        if let original = entry.originalImageFileName, let type = entry.originalImageType {
            candidates.append((original, NSPasteboard.PasteboardType(type)))
        }
        if let thumbnail = entry.imageFileName {
            candidates.append((thumbnail, .png))
        }
        let directory = imagesDir
        return await Task.detached(priority: .userInitiated) {
            for (fileName, type) in candidates where ImageStorage.isSafeFileName(fileName) {
                if let data = try? Data(contentsOf: directory.appendingPathComponent(fileName)) {
                    return (data, type)
                }
            }
            return nil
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
            try SecureFileStore.restrictExistingTree(at: iCloudSyncDirectory)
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
        guard localWritesAllowed, preferences.iCloudSyncEnabled else { return nil }
        let iCloudRoot = iCloudSyncDirectory.deletingLastPathComponent()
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
        } else if !preferences.iCloudSyncEnabled {
            revokePendingICloudWrites()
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
        let startup = HistoryStartup.run(
            historyURL: storageURL, imagesDirectory: imagesDir, trustedRoot: trustedStorageRoot)
        let result = startup.loadResult
        entries = result.entries
        localWritesAllowed = result.allowsOverwrite
        backupProtectedImageFileNames = startup.protectedImageFileNames
        if let cleanupError = startup.cleanupError {
            Self.logger.error("Failed to clean orphaned images: \(cleanupError.localizedDescription, privacy: .public)")
        } else if !startup.removedOrphans.isEmpty {
            Self.logger.info("Removed \(startup.removedOrphans.count) orphaned image files")
        }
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

    private func removeUnreferencedImageFiles(of removed: [ClipboardEntry]) {
        let names = ImageStorage.unreferencedFileNames(of: removed, remaining: entries)
            .filter { !backupProtectedImageFileNames.contains($0) }
        guard !names.isEmpty else { return }
        do {
            try ImageStorage.removeFiles(named: names, in: imagesDir, under: trustedStorageRoot)
        } catch {
            Self.logger.error("Failed to remove image files: \(error.localizedDescription, privacy: .public)")
        }
    }
}
