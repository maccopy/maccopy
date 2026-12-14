import Foundation

public final class HistoryFilterCache {
    public typealias Matcher = (ClipboardEntry, String) -> Bool

    private let matches: Matcher
    private var cachedRevision: Int?
    private var cachedQuery = ""
    private var cachedResult: [ClipboardEntry] = []

    public private(set) var matchEvaluations = 0
    public private(set) var fullRebuilds = 0

    public init(matches: @escaping Matcher = ClipboardHistory.matches) {
        self.matches = matches
    }

    public func filtered(_ entries: [ClipboardEntry], revision: Int, query: String) -> [ClipboardEntry] {
        if cachedRevision == revision {
            if query == cachedQuery { return cachedResult }
            if !cachedQuery.isEmpty, query.hasPrefix(cachedQuery) {
                return store(applying(query, to: cachedResult), revision: revision, query: query)
            }
        }
        fullRebuilds += 1
        let sorted = ClipboardHistory.pinnedFirst(entries)
        let result = query.isEmpty ? sorted : applying(query, to: sorted)
        return store(result, revision: revision, query: query)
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

    private func store(_ result: [ClipboardEntry], revision: Int, query: String) -> [ClipboardEntry] {
        cachedRevision = revision
        cachedQuery = query
        cachedResult = result
        return result
    }
}
