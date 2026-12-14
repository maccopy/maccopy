import Foundation

public struct HistoryPartition: Equatable {
    public let kept: [ClipboardEntry]
    public let removed: [ClipboardEntry]

    public init(kept: [ClipboardEntry], removed: [ClipboardEntry]) {
        self.kept = kept
        self.removed = removed
    }
}

public enum ClipboardHistory {
    public static func shouldAddText(_ content: String, to entries: [ClipboardEntry]) -> Bool {
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        let topUnpinned = entries.first { !$0.isPinned }
        return topUnpinned?.text != content
    }

    public static func removingUnpinnedTextDuplicates(
        of content: String, from entries: [ClipboardEntry]
    ) -> [ClipboardEntry] {
        entries.filter { !($0.type == .text && $0.text == content && !$0.isPinned) }
    }

    public static func containsFile(_ url: URL, in entries: [ClipboardEntry]) -> Bool {
        entries.contains { $0.type == .file && $0.fileURLString == url.absoluteString }
    }

    public static func trimmingUnpinned(
        _ entries: [ClipboardEntry], maxEntries: Int
    ) -> HistoryPartition {
        let unpinned = entries.filter { !$0.isPinned }
        let overflow = max(0, unpinned.count - max(0, maxEntries))
        let removed = Array(unpinned.suffix(overflow).reversed())
        let removedIDs = Set(removed.map(\.id))
        return HistoryPartition(
            kept: entries.filter { !removedIDs.contains($0.id) }, removed: removed)
    }

    public static func clearingUnpinned(_ entries: [ClipboardEntry]) -> HistoryPartition {
        HistoryPartition(
            kept: entries.filter { $0.isPinned }, removed: entries.filter { !$0.isPinned })
    }

    public static func togglingPin(of id: UUID, in entries: [ClipboardEntry]) -> [ClipboardEntry]? {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return nil }
        var updated = entries
        updated[index].isPinned.toggle()
        return updated
    }

    public static func pinnedFirst(_ entries: [ClipboardEntry]) -> [ClipboardEntry] {
        entries.filter { $0.isPinned } + entries.filter { !$0.isPinned }
    }

    public static func filtered(_ entries: [ClipboardEntry], matching query: String) -> [ClipboardEntry] {
        let sorted = pinnedFirst(entries)
        guard !query.isEmpty else { return sorted }
        return sorted.filter { $0.searchableText.localizedCaseInsensitiveContains(query) }
    }
}
