import XCTest
import MaccopyCore

final class FaviconResolutionTests: XCTestCase {
    private let page = URL(string: "https://www.example.com/docs/page")!

    func testDefaultFaviconComesFromSameHost() {
        XCTAssertEqual(
            LinkPreviewParser.defaultFaviconURL(for: page)?.absoluteString,
            "https://www.example.com/favicon.ico"
        )
    }

    func testNoFaviconForDisallowedPage() {
        XCTAssertNil(LinkPreviewParser.defaultFaviconURL(for: URL(string: "https://localhost/a")!))
        XCTAssertNil(LinkPreviewParser.defaultFaviconURL(for: URL(string: "http://example.com/a")!))
        XCTAssertNil(LinkPreviewParser.basePreview(urlString: "https://localhost/a")?.faviconURL)
    }

    func testBasePreviewNeverUsesGoogleFavicons() {
        let preview = LinkPreviewParser.basePreview(urlString: "https://example.org/x")
        XCTAssertEqual(preview?.faviconURL, "https://example.org/favicon.ico")
        XCTAssertFalse(preview?.faviconURL?.contains("google") ?? true)
    }

    func testIconHrefFromLinkTagInAnyAttributeOrder() {
        XCTAssertEqual(
            LinkPreviewParser.iconHref(fromHTML: #"<link rel="icon" href="/static/icon.png">"#),
            "/static/icon.png"
        )
        XCTAssertEqual(
            LinkPreviewParser.iconHref(fromHTML: #"<LINK href='/i.ico' type="image/x-icon" REL='shortcut icon'>"#),
            "/i.ico"
        )
        XCTAssertEqual(
            LinkPreviewParser.iconHref(
                fromHTML: #"<link rel="stylesheet" href="/a.css"><link rel="apple-touch-icon" href="/t.png"><link rel=icon href=/f.png>"#
            ),
            "/f.png"
        )
        XCTAssertNil(LinkPreviewParser.iconHref(fromHTML: #"<link rel="stylesheet" href="/a.css">"#))
    }

    func testRelativeIconResolvesAgainstPage() {
        XCTAssertEqual(
            LinkPreviewParser.faviconURL(for: page, iconHref: "../img/icon.png")?.absoluteString,
            "https://www.example.com/img/icon.png"
        )
        XCTAssertEqual(
            LinkPreviewParser.faviconURL(for: page, iconHref: "https://WWW.example.com/i.png")?.absoluteString,
            "https://WWW.example.com/i.png"
        )
    }

    func testIconFromOtherOrUnsafeOriginFallsBackToFaviconIco() {
        let fallback = "https://www.example.com/favicon.ico"
        for href in [
            "https://cdn.other.com/icon.png", "http://www.example.com/icon.png", "https://www.google.com/s2/favicons?domain=x",
            "/icon.png?v=2", "data:image/png;base64,AAAA", "//evil.com/i.png", "https://www.example.com:8443/i.png",
        ] {
            XCTAssertEqual(LinkPreviewParser.faviconURL(for: page, iconHref: href)?.absoluteString, fallback, href)
        }
        XCTAssertEqual(LinkPreviewParser.faviconURL(for: page, iconHref: nil)?.absoluteString, fallback)
    }
}
