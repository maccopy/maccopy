import AppKit
import Foundation
import MaccopyCore

actor LinkPreviewFetcher {
    static let shared = LinkPreviewFetcher()

    private static let htmlMimeTypes: Set<String> = ["text/html", "application/xhtml+xml"]

    private var cache: [String: LinkPreview] = [:]
    private var inFlight: [String: Task<LinkPreview?, Never>] = [:]

    func fetch(urlString: String) async -> LinkPreview? {
        if let cached = cache[urlString] { return cached }

        if let existing = inFlight[urlString] {
            return await existing.value
        }

        let task = Task<LinkPreview?, Never> { [weak self] in
            guard let self else { return nil }
            return await self.perform(urlString: urlString)
        }
        inFlight[urlString] = task
        let result = await task.value
        inFlight.removeValue(forKey: urlString)
        if let result { cache[urlString] = result }
        return result
    }

    private func perform(urlString: String) async -> LinkPreview? {
        guard let url = URL(string: urlString),
            var preview = LinkPreviewParser.basePreview(urlString: urlString)
        else { return nil }
        guard LinkFetchPolicy.isAllowed(url),
            let html = await fetchHTMLPrefix(url: url)
        else { return preview }
        preview.title = LinkPreviewParser.title(fromHTML: html)
        preview.faviconURL = LinkPreviewParser.faviconURL(
            for: url,
            iconHref: LinkPreviewParser.iconHref(fromHTML: html)
        )?.absoluteString
        return preview
    }

    private func fetchHTMLPrefix(url: URL) async -> String? {
        guard
            let (data, response) = await GuardedHTTPClient.shared.fetchPrefix(
                of: url,
                maxBytes: LinkFetchPolicy.maxPageBytes,
                accept: "text/html,application/xhtml+xml"
            ),
            let mimeType = response.mimeType?.lowercased(),
            Self.htmlMimeTypes.contains(mimeType)
        else { return nil }
        return String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    }
}

func loadFaviconImage(from urlString: String) async -> NSImage? {
    guard let url = URL(string: urlString),
        let (data, response) = await GuardedHTTPClient.shared.fetchPrefix(
            of: url,
            maxBytes: LinkFetchPolicy.maxFaviconBytes,
            accept: "image/*"
        ),
        data.count < LinkFetchPolicy.maxFaviconBytes,
        response.mimeType?.lowercased().hasPrefix("image/") ?? false
    else { return nil }
    return NSImage(data: data)
}
