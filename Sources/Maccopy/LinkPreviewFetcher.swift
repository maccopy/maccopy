import AppKit
import Foundation
import MaccopyCore

actor LinkPreviewFetcher {
    static let shared = LinkPreviewFetcher()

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
        preview.title = await fetchTitle(url: url)
        return preview
    }

    private func fetchTitle(url: URL) async -> String? {
        var request = URLRequest(url: url, timeoutInterval: 5)
        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36",
            forHTTPHeaderField: "User-Agent")
        request.setValue("text/html", forHTTPHeaderField: "Accept")

        guard let (data, response) = try? await URLSession.shared.data(for: request),
            (response as? HTTPURLResponse)?.statusCode == 200,
            let html = String(data: data, encoding: .utf8)
                ?? String(data: data, encoding: .isoLatin1)
        else { return nil }

        return LinkPreviewParser.title(fromHTML: html)
    }
}

func loadFaviconImage(from urlString: String) async -> NSImage? {
    guard let url = URL(string: urlString),
        let (data, _) = try? await URLSession.shared.data(from: url)
    else { return nil }
    return NSImage(data: data)
}
