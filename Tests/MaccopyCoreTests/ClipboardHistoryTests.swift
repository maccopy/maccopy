import XCTest
import MaccopyCore

final class ClipboardHistoryTests: XCTestCase {
    func testShouldAddTextRejectsBlankContent() {
        XCTAssertFalse(ClipboardHistory.shouldAddText("", to: []))
        XCTAssertFalse(ClipboardHistory.shouldAddText("  \n\t ", to: []))
    }

    func testShouldAddTextRejectsSameTextAsTopUnpinnedEntry() {
        let entries = [pinned(.makeText("pinned")), .makeText("hello"), .makeText("older")]
        XCTAssertFalse(ClipboardHistory.shouldAddText("hello", to: entries))
    }

    func testShouldAddTextAcceptsTextMatchingOnlyPinnedEntry() {
        let entries = [pinned(.makeText("hello")), .makeText("other")]
        XCTAssertTrue(ClipboardHistory.shouldAddText("hello", to: entries))
    }

    func testShouldAddTextAcceptsTextMatchingOlderUnpinnedEntry() {
        let entries = [.makeText("newest"), ClipboardEntry.makeText("hello")]
        XCTAssertTrue(ClipboardHistory.shouldAddText("hello", to: entries))
    }

    func testRemovingDuplicatesKeepsPinnedAndOtherTypes() {
        let pinnedCopy = pinned(.makeText("dup"))
        let unpinnedCopy = ClipboardEntry.makeText("dup")
        let other = ClipboardEntry.makeText("other")
        let image = ClipboardEntry.makeImage(fileName: "a.png")
        let result = ClipboardHistory.removingUnpinnedTextDuplicates(
            of: "dup", from: [pinnedCopy, unpinnedCopy, other, image])
        XCTAssertEqual(result.map(\.id), [pinnedCopy.id, other.id, image.id])
    }

    func testContainsFileMatchesByAbsoluteURL() {
        let url = URL(fileURLWithPath: "/tmp/report.pdf")
        let entries = [ClipboardEntry.makeFile(url: url)]
        XCTAssertTrue(ClipboardHistory.containsFile(url, in: entries))
        XCTAssertFalse(
            ClipboardHistory.containsFile(URL(fileURLWithPath: "/tmp/other.pdf"), in: entries))
    }

    func testTrimmingRemovesOldestUnpinnedAndKeepsPinned() {
        let newest = ClipboardEntry.makeText("1")
        let pinnedOld = pinned(.makeText("p"))
        let middle = ClipboardEntry.makeText("2")
        let oldest = ClipboardEntry.makeText("3")
        let partition = ClipboardHistory.trimmingUnpinned(
            [newest, pinnedOld, middle, oldest], maxEntries: 1)
        XCTAssertEqual(partition.kept.map(\.id), [newest.id, pinnedOld.id])
        XCTAssertEqual(partition.removed.map(\.id), [oldest.id, middle.id])
    }

    func testTrimmingUnderLimitRemovesNothing() {
        let entries = [ClipboardEntry.makeText("a"), .makeText("b")]
        let partition = ClipboardHistory.trimmingUnpinned(entries, maxEntries: 5)
        XCTAssertEqual(partition.kept, entries)
        XCTAssertTrue(partition.removed.isEmpty)
    }

    func testTrimmingWithZeroLimitKeepsOnlyPinned() {
        let keep = pinned(.makeText("keep"))
        let partition = ClipboardHistory.trimmingUnpinned(
            [.makeText("a"), keep, .makeText("b")], maxEntries: 0)
        XCTAssertEqual(partition.kept, [keep])
        XCTAssertEqual(partition.removed.count, 2)
    }

    func testClearingUnpinnedKeepsOnlyPinned() {
        let keep = pinned(.makeText("keep"))
        let drop = ClipboardEntry.makeText("drop")
        let partition = ClipboardHistory.clearingUnpinned([drop, keep])
        XCTAssertEqual(partition.kept, [keep])
        XCTAssertEqual(partition.removed, [drop])
    }

    func testTogglingPinFlipsOnlyTargetEntry() throws {
        let target = ClipboardEntry.makeText("a")
        let other = ClipboardEntry.makeText("b")
        let once = try XCTUnwrap(ClipboardHistory.togglingPin(of: target.id, in: [target, other]))
        XCTAssertEqual(once.map(\.isPinned), [true, false])
        let twice = try XCTUnwrap(ClipboardHistory.togglingPin(of: target.id, in: once))
        XCTAssertEqual(twice.map(\.isPinned), [false, false])
    }

    func testTogglingPinOfUnknownIDReturnsNil() {
        XCTAssertNil(ClipboardHistory.togglingPin(of: UUID(), in: [.makeText("a")]))
    }

    func testPinnedFirstPreservesRelativeOrder() {
        let a = ClipboardEntry.makeText("a")
        let b = pinned(.makeText("b"))
        let c = ClipboardEntry.makeText("c")
        let d = pinned(.makeText("d"))
        XCTAssertEqual(
            ClipboardHistory.pinnedFirst([a, b, c, d]).map(\.id), [b.id, d.id, a.id, c.id])
    }

    func testFilteredWithEmptyQueryReturnsPinnedFirst() {
        let a = ClipboardEntry.makeText("a")
        let b = pinned(.makeText("b"))
        XCTAssertEqual(ClipboardHistory.filtered([a, b], matching: "").map(\.id), [b.id, a.id])
    }

    func testFilteredIsCaseInsensitive() {
        let hello = ClipboardEntry.makeText("Hello World")
        let other = ClipboardEntry.makeText("bye")
        XCTAssertEqual(
            ClipboardHistory.filtered([hello, other], matching: "WORLD").map(\.id), [hello.id])
    }

    func testFilteredMatchesLinkPreviewTitleAndDomain() {
        var link = ClipboardEntry.makeText("https://example.com/x")
        link.linkPreview = LinkPreview(title: "Docs Page", domain: "example.com", faviconURL: nil)
        XCTAssertEqual(ClipboardHistory.filtered([link], matching: "docs page").count, 1)
        XCTAssertEqual(ClipboardHistory.filtered([link], matching: "EXAMPLE.COM").count, 1)
    }

    func testFilteredMatchesImageAndFileKeywords() {
        let image = ClipboardEntry.makeImage(fileName: "x.png")
        let file = ClipboardEntry.makeFile(url: URL(fileURLWithPath: "/tmp/notes.txt"))
        XCTAssertEqual(ClipboardHistory.filtered([image, file], matching: "photo"), [image])
        XCTAssertEqual(ClipboardHistory.filtered([image, file], matching: "notes"), [file])
    }
}
