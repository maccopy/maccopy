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

    public static func shouldAddImage(withHash hash: String, to entries: [ClipboardEntry]) -> Bool {
        entries.first { !$0.isPinned }?.imageContentHash != hash
    }

    public static func removingUnpinnedImageDuplicates(
        withHash hash: String, from entries: [ClipboardEntry]
    ) -> HistoryPartition {
        var kept: [ClipboardEntry] = []
        var removed: [ClipboardEntry] = []
        kept.reserveCapacity(entries.count)
        for entry in entries {
            if entry.type == .image, !entry.isPinned, entry.imageContentHash == hash {
                removed.append(entry)
            } else {
                kept.append(entry)
            }
        }
        return HistoryPartition(kept: kept, removed: removed)
    }

    public static func trimmingUnpinned(
        _ entries: [ClipboardEntry], maxEntries: Int
    ) -> HistoryPartition {
        let allowedUnpinned = max(0, maxEntries)
        var kept: [ClipboardEntry] = []
        var removed: [ClipboardEntry] = []
        kept.reserveCapacity(min(entries.count, allowedUnpinned))
        var unpinnedSeen = 0
        for entry in entries {
            if entry.isPinned {
                kept.append(entry)
                continue
            }
            unpinnedSeen += 1
            if unpinnedSeen <= allowedUnpinned {
                kept.append(entry)
            } else {
                removed.append(entry)
            }
        }
        return HistoryPartition(kept: kept, removed: removed.reversed())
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
        return sorted.filter { matches($0, query: query) }
    }

    public static func matches(_ entry: ClipboardEntry, query: String) -> Bool {
        entry.searchableText.localizedCaseInsensitiveContains(query)
    }
}
