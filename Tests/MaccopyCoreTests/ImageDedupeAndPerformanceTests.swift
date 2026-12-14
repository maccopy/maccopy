import XCTest
import MaccopyCore

final class ImageDedupeAndPerformanceTests: XCTestCase {
    private func image(_ hash: String) -> ClipboardEntry {
        ClipboardEntry.makeImage(
            thumbnailFileName: "\(hash)-thumb.png", originalFileName: nil, originalType: nil, contentHash: hash)
    }

    func testShouldAddImageSkipsSameHashAtTop() {
        let entries = [image("a"), image("b")]
        XCTAssertFalse(ClipboardHistory.shouldAddImage(withHash: "a", to: entries))
        XCTAssertTrue(ClipboardHistory.shouldAddImage(withHash: "b", to: entries))
        XCTAssertTrue(ClipboardHistory.shouldAddImage(withHash: "a", to: []))
    }

    func testRemovingImageDuplicatesKeepsPinnedAndOtherHashes() {
        let pinnedCopy = pinned(image("a"))
        let unpinnedCopy = image("a")
        let other = image("b")
        let text = ClipboardEntry.makeText("a")
        let partition = ClipboardHistory.removingUnpinnedImageDuplicates(
            withHash: "a", from: [pinnedCopy, unpinnedCopy, other, text])
        XCTAssertEqual(partition.kept.map(\.id), [pinnedCopy.id, other.id, text.id])
        XCTAssertEqual(partition.removed.map(\.id), [unpinnedCopy.id])
    }

    func testTrimmingIsLinearOnLargeHistories() {
        let entries = (0..<200_000).map { index -> ClipboardEntry in
            let entry = ClipboardEntry.makeText("item \(index)")
            return index % 10 == 0 ? pinned(entry) : entry
        }
        let start = Date()
        let partition = ClipboardHistory.trimmingUnpinned(entries, maxEntries: 1000)
        let elapsed = Date().timeIntervalSince(start)
        XCTAssertEqual(partition.kept.count, 20_000 + 1000)
        XCTAssertEqual(partition.removed.count, 180_000 - 1000)
        XCTAssertEqual(partition.removed.first?.text, "item 199999")
        XCTAssertLessThan(elapsed, 2.0)
    }

    func testFilterCacheReusesResultForSameRevisionAndQuery() {
        let entries = (0..<1000).map { ClipboardEntry.makeText("entry \($0)") }
        let cache = HistoryFilterCache()
        let first = cache.filtered(entries, revision: 1, query: "entry 9")
        XCTAssertEqual(cache.matchEvaluations, 1000)
        for _ in 0..<100 {
            XCTAssertEqual(cache.filtered(entries, revision: 1, query: "entry 9"), first)
        }
        XCTAssertEqual(cache.matchEvaluations, 1000)
        XCTAssertEqual(cache.fullRebuilds, 1)
        XCTAssertEqual(first.count, ClipboardHistory.filtered(entries, matching: "entry 9").count)
    }

    func testFilterCacheNarrowsFromPreviousResultWhenQueryGrows() {
        let entries = (0..<1000).map { ClipboardEntry.makeText("entry \($0)") }
        let cache = HistoryFilterCache()
        let broad = cache.filtered(entries, revision: 1, query: "entry 9")
        let narrow = cache.filtered(entries, revision: 1, query: "entry 99")
        XCTAssertEqual(cache.matchEvaluations, 1000 + broad.count)
        XCTAssertEqual(cache.fullRebuilds, 1)
        XCTAssertEqual(narrow, ClipboardHistory.filtered(entries, matching: "entry 99"))
    }

    func testFilterCacheRebuildsWhenRevisionChangesOrQueryShrinks() {
        let entries = [ClipboardEntry.makeText("alpha"), pinned(.makeText("beta"))]
        let cache = HistoryFilterCache()
        XCTAssertEqual(cache.filtered(entries, revision: 1, query: "").map(\.text), ["beta", "alpha"])
        XCTAssertEqual(cache.filtered(entries, revision: 1, query: "alp").map(\.text), ["alpha"])
        XCTAssertEqual(cache.filtered(entries, revision: 1, query: "a").map(\.text), ["beta", "alpha"])
        let updated = entries + [ClipboardEntry.makeText("gamma")]
        XCTAssertEqual(cache.filtered(updated, revision: 2, query: "a").map(\.text), ["beta", "alpha", "gamma"])
        XCTAssertEqual(cache.fullRebuilds, 4)
    }

    func testFilterMatchesReferenceImplementationAcrossQueries() {
        let entries = (0..<1000).map { index -> ClipboardEntry in
            let entry = ClipboardEntry.makeText(index % 3 == 0 ? "Report \(index)" : "note \(index)")
            return index % 7 == 0 ? pinned(entry) : entry
        }
        let cache = HistoryFilterCache()
        for query in ["", "r", "re", "rep", "REPORT 1", "note", "no", "x"] {
            XCTAssertEqual(
                cache.filtered(entries, revision: 1, query: query),
                ClipboardHistory.filtered(entries, matching: query),
                query
            )
        }
    }

    func testFilteringThousandEntriesWithCacheIsFast() {
        let entries = (0..<1000).map { ClipboardEntry.makeText("clipboard entry number \($0)") }
        let cache = HistoryFilterCache()
        measure {
            for revision in 0..<20 {
                _ = cache.filtered(entries, revision: revision, query: "number 5")
                for _ in 0..<50 { _ = cache.filtered(entries, revision: revision, query: "number 5") }
            }
        }
    }
}
