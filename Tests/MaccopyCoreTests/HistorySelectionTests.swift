import XCTest
@testable import MaccopyCore

final class HistorySelectionTests: XCTestCase {
    private let ids = ["a", "b", "c"]

    func testMovesWithinBounds() {
        XCTAssertEqual(HistorySelection.moved(from: "a", by: 1, in: ids), "b")
        XCTAssertEqual(HistorySelection.moved(from: "c", by: 1, in: ids), "c")
        XCTAssertEqual(HistorySelection.moved(from: "a", by: -1, in: ids), "a")
        XCTAssertEqual(HistorySelection.moved(from: nil, by: 1, in: ids), "a")
        XCTAssertNil(HistorySelection.moved(from: "a", by: 1, in: [String]()))
    }

    func testSelectionAfterRemovingKeepsPosition() {
        XCTAssertEqual(HistorySelection.afterRemoving("b", from: ids), "c")
        XCTAssertEqual(HistorySelection.afterRemoving("c", from: ids), "b")
        XCTAssertNil(HistorySelection.afterRemoving("a", from: ["a"]))
        XCTAssertEqual(HistorySelection.afterRemoving("z", from: ids), "a")
    }

    func testResolvedFallsBackToFirst() {
        XCTAssertEqual(HistorySelection.resolved("b", in: ids), "b")
        XCTAssertEqual(HistorySelection.resolved("z", in: ids), "a")
        XCTAssertNil(HistorySelection.resolved("z", in: [String]()))
    }

    func testQuickPasteNumbers() {
        XCTAssertEqual(HistorySelection.quickPasteNumber(forIndex: 0), 1)
        XCTAssertEqual(HistorySelection.quickPasteNumber(forIndex: 8), 9)
        XCTAssertNil(HistorySelection.quickPasteNumber(forIndex: 9))
        XCTAssertEqual(HistorySelection.index(forQuickPasteNumber: 3, count: 5), 2)
        XCTAssertNil(HistorySelection.index(forQuickPasteNumber: 6, count: 5))
        XCTAssertNil(HistorySelection.index(forQuickPasteNumber: 0, count: 5))
        XCTAssertNil(HistorySelection.index(forQuickPasteNumber: 10, count: 20))
    }
}
