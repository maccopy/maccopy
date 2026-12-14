import Darwin
import Foundation
import MaccopyCore

final class GuardedHTTPClient: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    static let shared = GuardedHTTPClient()

    private let redirectLock = NSLock()
    private var redirectCounts: [Int: Int] = [:]

    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = LinkFetchPolicy.requestTimeout
        configuration.timeoutIntervalForResource = LinkFetchPolicy.requestTimeout * 2
        configuration.httpMaximumConnectionsPerHost = 2
        return URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    }()

    func fetchPrefix(of url: URL, maxBytes: Int, accept: String) async -> (Data, HTTPURLResponse)? {
        guard LinkFetchPolicy.isAllowed(url), await Self.resolvesToPublicAddresses(url) else { return nil }

        var request = URLRequest(url: url, timeoutInterval: LinkFetchPolicy.requestTimeout)
        request.httpShouldHandleCookies = false
        request.setValue(accept, forHTTPHeaderField: "Accept")
        request.setValue("bytes=0-\(maxBytes - 1)", forHTTPHeaderField: "Range")
        request.setValue("Maccopy link preview", forHTTPHeaderField: "User-Agent")

        do {
            let (bytes, response) = try await session.bytes(for: request)
            defer { bytes.task.cancel() }
            guard let http = response as? HTTPURLResponse, [200, 206].contains(http.statusCode) else {
                return nil
            }
            if http.expectedContentLength > 0, http.expectedContentLength > Int64(maxBytes) * 4 {
                return nil
            }
            var data = Data()
            data.reserveCapacity(min(maxBytes, 64 * 1024))
            for try await byte in bytes {
                data.append(byte)
                if data.count >= maxBytes { break }
            }
            return (data, http)
        } catch {
            return nil
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        guard let url = request.url,
            LinkFetchPolicy.isAllowed(url),
            registerRedirect(for: task.taskIdentifier) <= LinkFetchPolicy.maxRedirects,
            await Self.resolvesToPublicAddresses(url)
        else { return nil }
        return request
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        redirectLock.lock()
        redirectCounts.removeValue(forKey: task.taskIdentifier)
        redirectLock.unlock()
    }

    private func registerRedirect(for taskIdentifier: Int) -> Int {
        redirectLock.lock()
        defer { redirectLock.unlock() }
        let count = (redirectCounts[taskIdentifier] ?? 0) + 1
        redirectCounts[taskIdentifier] = count
        return count
    }

    private static func resolvesToPublicAddresses(_ url: URL) async -> Bool {
        guard let host = url.host else { return false }
        let addresses = await Task.detached(priority: .utility) { resolveAddresses(host: host) }.value
        return LinkFetchPolicy.areAllPublic(addresses)
    }

    private static func resolveAddresses(host: String) -> [String] {
        var hints = addrinfo()
        hints.ai_family = AF_UNSPEC
        hints.ai_socktype = SOCK_STREAM
        var head: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, "443", &hints, &head) == 0, let first = head else { return [] }
        defer { freeaddrinfo(first) }

        var addresses: [String] = []
        var cursor: UnsafeMutablePointer<addrinfo>? = first
        while let info = cursor {
            var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(
                info.pointee.ai_addr, info.pointee.ai_addrlen,
                &buffer, socklen_t(buffer.count), nil, 0, NI_NUMERICHOST
            ) == 0 {
                addresses.append(String(cString: buffer))
            }
            cursor = info.pointee.ai_next
        }
        return addresses
    }
}
