import XCTest
import MaccopyCore

final class ClipboardEntryTests: XCTestCase {
    func testIsURLAcceptsHTTPAndHTTPSWithSurroundingWhitespace() {
        XCTAssertTrue(ClipboardEntry.makeText("https://example.com").isURL)
        XCTAssertTrue(ClipboardEntry.makeText("  http://example.com/path?q=1\n").isURL)
    }

    func testIsURLRejectsOtherSchemesAndSpaces() {
        XCTAssertFalse(ClipboardEntry.makeText("ftp://example.com").isURL)
        XCTAssertFalse(ClipboardEntry.makeText("https://example.com and more").isURL)
        XCTAssertFalse(ClipboardEntry.makeText("https://a.com\nhttps://b.com").isURL)
        XCTAssertFalse(ClipboardEntry.makeImage(fileName: "https://x.png").isURL)
    }

    func testFileExtensionIsUppercasedForFilesOnly() {
        XCTAssertEqual(
            ClipboardEntry.makeFile(url: URL(fileURLWithPath: "/tmp/a.pdf")).fileExtension, "PDF")
        XCTAssertNil(ClipboardEntry.makeFile(url: URL(fileURLWithPath: "/tmp/Makefile")).fileExtension)
        XCTAssertNil(ClipboardEntry.makeText("a.pdf").fileExtension)
    }

    func testCodableRoundTrip() throws {
        var entry = ClipboardEntry.makeText("hello", date: Date(timeIntervalSince1970: 1_700_000_000))
        entry.isPinned = true
        entry.linkPreview = LinkPreview(title: "T", domain: "d.com", faviconURL: "f")
        let data = try JSONEncoder().encode([entry])
        XCTAssertEqual(try JSONDecoder().decode([ClipboardEntry].self, from: data), [entry])
    }

    func testDecodingLegacyEntryDefaultsTypeAndPin() throws {
        let json = #"[{"id":"7B1C5D2E-0000-4000-8000-000000000001","text":"old","date":0}]"#
        let decoded = try JSONDecoder().decode([ClipboardEntry].self, from: Data(json.utf8))
        XCTAssertEqual(decoded.first?.type, .text)
        XCTAssertEqual(decoded.first?.isPinned, false)
        XCTAssertEqual(decoded.first?.text, "old")
    }
}
