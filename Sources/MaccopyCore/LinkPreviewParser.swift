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

    private static let linkTagPattern = #"<link\b[^>]*>"#
    private static let attributePattern = #"([a-zA-Z-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))"#

    public static func defaultFaviconURL(for pageURL: URL) -> URL? {
        guard LinkFetchPolicy.isAllowed(pageURL), let host = pageURL.host else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = "/favicon.ico"
        return components.url
    }

    public static func faviconURL(for pageURL: URL, iconHref: String?) -> URL? {
        guard let iconHref,
            let resolved = URL(string: iconHref.trimmingCharacters(in: .whitespacesAndNewlines), relativeTo: pageURL)?
                .absoluteURL,
            let pageHost = pageURL.host?.lowercased(),
            resolved.host?.lowercased() == pageHost,
            LinkFetchPolicy.isAllowed(resolved)
        else { return defaultFaviconURL(for: pageURL) }
        return resolved
    }

    public static func basePreview(urlString: String) -> LinkPreview? {
        guard let url = URL(string: urlString), let domain = domain(from: url) else { return nil }
        return LinkPreview(title: nil, domain: domain, faviconURL: defaultFaviconURL(for: url)?.absoluteString)
    }

    public static func iconHref(fromHTML html: String) -> String? {
        guard let linkRegex = try? NSRegularExpression(pattern: linkTagPattern, options: .caseInsensitive)
        else { return nil }
        for match in linkRegex.matches(in: html, range: NSRange(html.startIndex..., in: html)) {
            guard let range = Range(match.range, in: html) else { continue }
            let attributes = tagAttributes(String(html[range]))
            let relTokens = (attributes["rel"] ?? "").lowercased().split(separator: " ")
            guard relTokens.contains("icon"), let href = attributes["href"], !href.isEmpty else { continue }
            return decodeHTMLEntities(href)
        }
        return nil
    }

    private static func tagAttributes(_ tag: String) -> [String: String] {
        guard let regex = try? NSRegularExpression(pattern: attributePattern) else { return [:] }
        var attributes: [String: String] = [:]
        for match in regex.matches(in: tag, range: NSRange(tag.startIndex..., in: tag)) {
            guard let nameRange = Range(match.range(at: 1), in: tag) else { continue }
            let value = (2...4).lazy
                .compactMap { Range(match.range(at: $0), in: tag).map { String(tag[$0]) } }
                .first ?? ""
            attributes[tag[nameRange].lowercased()] = value
        }
        return attributes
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
