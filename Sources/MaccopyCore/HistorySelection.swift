import Foundation

public enum HistorySelection {
    public static func moved<ID: Equatable>(from current: ID?, by delta: Int, in ids: [ID]) -> ID? {
        guard !ids.isEmpty else { return nil }
        let index = current.flatMap { ids.firstIndex(of: $0) } ?? -1
        let next = min(max(index + delta, 0), ids.count - 1)
        return ids[next]
    }

    public static func afterRemoving<ID: Equatable>(_ removed: ID, from ids: [ID]) -> ID? {
        guard let index = ids.firstIndex(of: removed) else { return ids.first }
        var remaining = ids
        remaining.remove(at: index)
        guard !remaining.isEmpty else { return nil }
        return remaining[min(index, remaining.count - 1)]
    }

    public static func resolved<ID: Equatable>(_ current: ID?, in ids: [ID]) -> ID? {
        if let current, ids.contains(current) { return current }
        return ids.first
    }

    public static func quickPasteNumber(forIndex index: Int) -> Int? {
        index >= 0 && index < PopoverMetrics.quickPasteSlots ? index + 1 : nil
    }

    public static func index(forQuickPasteNumber number: Int, count: Int) -> Int? {
        let index = number - 1
        return index >= 0 && index < min(count, PopoverMetrics.quickPasteSlots) ? index : nil
    }
}
