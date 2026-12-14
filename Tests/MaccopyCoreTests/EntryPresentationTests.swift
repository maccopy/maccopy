import XCTest
@testable import MaccopyCore

final class EntryPresentationTests: XCTestCase {
    func testTextIsSingleLineWithCharacterCount() {
        let entry = ClipboardEntry.makeText("first line\nsecond\tline")
        let presentation = EntryPresentation(entry: entry)
        XCTAssertEqual(presentation.kind, .text)
        XCTAssertEqual(presentation.title, "first line second line")
        XCTAssertEqual(presentation.detail, "22 characters")
    }

    func testLinkUsesPreviewTitleAndDomain() {
        var entry = ClipboardEntry.makeText("https://example.com/page")
        entry.linkPreview = LinkPreview(title: "Example", domain: "example.com", faviconURL: nil)
        let presentation = EntryPresentation(entry: entry)
        XCTAssertEqual(presentation.kind, .link)
        XCTAssertEqual(presentation.title, "Example")
        XCTAssertEqual(presentation.detail, "example.com")
    }

    func testLinkWithoutPreviewShowsURL() {
        let presentation = EntryPresentation(entry: .makeText("https://example.com/page"))
        XCTAssertEqual(presentation.title, "https://example.com/page")
        XCTAssertNil(presentation.detail)
    }

    func testFileUsesSizeWhenKnown() {
        let entry = ClipboardEntry.makeFile(url: URL(fileURLWithPath: "/tmp/report.pdf"))
        XCTAssertEqual(EntryPresentation(entry: entry, fileSizeDescription: "2 MB").detail, "2 MB")
        XCTAssertEqual(EntryPresentation(entry: entry).detail, "PDF")
    }

    func testAccessibilityLabelNamesEverything() {
        var entry = ClipboardEntry.makeText("https://example.com")
        entry.linkPreview = LinkPreview(title: nil, domain: "example.com", faviconURL: nil)
        let label = EntryPresentation(entry: entry).accessibilityLabel(age: "2 min ago", isPinned: true, quickPasteNumber: 1)
        XCTAssertEqual(label, "Link, https://example.com, example.com, copied 2 min ago, pinned, Command 1 to paste")
    }

    func testAccessibilityLabelForTextOmitsCharacterCount() {
        let label = EntryPresentation(entry: .makeText("hello")).accessibilityLabel(age: "now", isPinned: false, quickPasteNumber: nil)
        XCTAssertEqual(label, "Text, hello, copied now")
    }
}
