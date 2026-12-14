import Foundation

public enum LinkPreviewParser {
    private static let ogTitlePatterns = [
        #"property="og:title"\s+content="([^"]+)""#,
        #"content="([^"]+)"\s+property="og:title""#,
    ]
    private static let titleTagPattern = #"<title[^>]*>([^<]+)</title>"#
    private static let htmlEntities: [(String, String)] = [
        ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"),
        ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"), ("&nbsp;", " "),
    ]

    public static func domain(from url: URL) -> String? {
        guard let host = url.host else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    public static func faviconURL(forDomain domain: String) -> String {
        "https://www.google.com/s2/favicons?domain=\(domain)&sz=32"
    }

    public static func basePreview(urlString: String) -> LinkPreview? {
        guard let url = URL(string: urlString), let domain = domain(from: url) else { return nil }
        return LinkPreview(title: nil, domain: domain, faviconURL: faviconURL(forDomain: domain))
    }

    public static func title(fromHTML html: String) -> String? {
        ogTitle(html: html) ?? titleTag(html: html)
    }

    public static func ogTitle(html: String) -> String? {
        for pattern in ogTitlePatterns {
            if let captured = firstCapture(pattern: pattern, in: html) {
                return captured
            }
        }
        return nil
    }

    public static func titleTag(html: String) -> String? {
        firstCapture(pattern: titleTagPattern, in: html)
    }

    public static func decodeHTMLEntities(_ text: String) -> String {
        var decoded = text
        for (entity, character) in htmlEntities {
            decoded = decoded.replacingOccurrences(of: entity, with: character)
        }
        return decoded
    }

    private static func firstCapture(pattern: String, in html: String) -> String? {
        guard
            let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
            let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
            let range = Range(match.range(at: 1), in: html)
        else { return nil }
        return decodeHTMLEntities(String(html[range]))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
