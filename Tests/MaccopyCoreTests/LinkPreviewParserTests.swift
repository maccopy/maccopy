import XCTest
import MaccopyCore

final class LinkPreviewParserTests: XCTestCase {
    func testDomainStripsLeadingWWW() {
        XCTAssertEqual(
            LinkPreviewParser.domain(from: URL(string: "https://www.example.com/a")!), "example.com")
        XCTAssertEqual(
            LinkPreviewParser.domain(from: URL(string: "https://docs.example.com")!),
            "docs.example.com")
    }

    func testBasePreviewBuildsDomainAndFavicon() {
        let preview = LinkPreviewParser.basePreview(urlString: "https://www.example.com/page")
        XCTAssertEqual(preview?.domain, "example.com")
        XCTAssertNil(preview?.title)
        XCTAssertEqual(
            preview?.faviconURL, "https://www.google.com/s2/favicons?domain=example.com&sz=32")
    }

    func testBasePreviewRejectsURLWithoutHost() {
        XCTAssertNil(LinkPreviewParser.basePreview(urlString: "not a url"))
        XCTAssertNil(LinkPreviewParser.basePreview(urlString: "mailto:someone"))
    }

    func testOGTitleWinsOverTitleTag() {
        let html = #"<head><title>Plain</title><meta property="og:title" content="Rich &amp; Bold"></head>"#
        XCTAssertEqual(LinkPreviewParser.title(fromHTML: html), "Rich & Bold")
    }

    func testOGTitleWithContentBeforeProperty() {
        let html = #"<meta content="Reversed" property="og:title">"#
        XCTAssertEqual(LinkPreviewParser.title(fromHTML: html), "Reversed")
    }

    func testFallsBackToTitleTagTrimmedAndDecoded() {
        let html = "<html><TITLE lang=\"en\">\n  A &lt;b&gt; &quot;c&quot; &#39;d&#39;  </TITLE></html>"
        XCTAssertEqual(LinkPreviewParser.title(fromHTML: html), "A <b> \"c\" 'd'")
    }

    func testReturnsNilWithoutTitle() {
        XCTAssertNil(LinkPreviewParser.title(fromHTML: "<html><body>nothing</body></html>"))
    }

    func testDecodeHTMLEntities() {
        XCTAssertEqual(
            LinkPreviewParser.decodeHTMLEntities("a&nbsp;b &apos;c&apos;"), "a b 'c'")
    }
}
