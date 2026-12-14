import Foundation

public final class HistoryFilterCache {
    public typealias Matcher = (ClipboardEntry, String) -> Bool

    private let matches: Matcher
    private var cachedRevision: Int?
    private var cachedSorted: [ClipboardEntry] = []
    private var cachedQuery = ""
    private var cachedResult: [ClipboardEntry] = []

    public private(set) var matchEvaluations = 0
    public private(set) var fullRebuilds = 0

    public init(matches: @escaping Matcher = ClipboardHistory.matches) {
        self.matches = matches
    }

    public func filtered(_ entries: [ClipboardEntry], revision: Int, query: String) -> [ClipboardEntry] {
        if cachedRevision == revision, query == cachedQuery { return cachedResult }
        if cachedRevision != revision {
            fullRebuilds += 1
            cachedSorted = ClipboardHistory.pinnedFirst(entries)
            cachedRevision = revision
        }
        cachedQuery = query
        cachedResult = query.isEmpty ? cachedSorted : applying(query, to: cachedSorted)
        return cachedResult
    }

    public func invalidate() {
        cachedRevision = nil
    }

    private func applying(_ query: String, to entries: [ClipboardEntry]) -> [ClipboardEntry] {
        entries.filter { entry in
            matchEvaluations += 1
            return matches(entry, query)
        }
    }
}
