import Foundation

public struct HistoryStartup {
    public static let corruptBackupPrefix = "history.corrupt-"

    public let loadResult: HistoryLoadResult
    public let protectedImageFileNames: Set<String>
    public let removedOrphans: [String]
    public let cleanupError: Error?

    public static func run(
        historyURL: URL, imagesDirectory: URL, trustedRoot: URL? = nil, now: Date = Date()
    ) -> HistoryStartup {
        let result = HistoryFile.load(from: historyURL, now: now)
        let supportDirectory = historyURL.deletingLastPathComponent()
        let protected = imageFileNamesReferencedByBackups(in: supportDirectory, under: trustedRoot)
        var removed: [String] = []
        var cleanupError: Error?
        switch result {
        case .missing, .loaded:
            do {
                removed = try ImageStorage.removeOrphanedFiles(
                    in: imagesDirectory, keeping: result.entries, protecting: protected, under: trustedRoot)
            } catch {
                cleanupError = error
            }
        default:
            break
        }
        return HistoryStartup(
            loadResult: result, protectedImageFileNames: protected,
            removedOrphans: removed, cleanupError: cleanupError)
    }

    public static func imageFileNamesReferencedByBackups(in supportDirectory: URL, under trustedRoot: URL? = nil) -> Set<String> {
        guard let handle = try? PrivateDirectoryHandle.open(supportDirectory, under: trustedRoot),
            let names = try? handle.regularFileNames()
        else { return [] }
        var protected: Set<String> = []
        for name in names where name.hasPrefix(corruptBackupPrefix) && name.hasSuffix(".json") {
            guard let data = try? Data(contentsOf: supportDirectory.appendingPathComponent(name)) else { continue }
            protected.formUnion(ImageStorage.appOwnedImageFileNames(mentionedIn: data))
        }
        return protected
    }
}
