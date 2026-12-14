import Foundation

public final class WriteGate: @unchecked Sendable {
    private let lock = NSLock()
    private var revokedThrough: [URL: UInt64] = [:]

    public init() {}

    public func revoke(_ url: URL, through generation: UInt64) {
        lock.lock()
        defer { lock.unlock() }
        revokedThrough[url] = max(revokedThrough[url] ?? 0, generation)
    }

    public func allows(_ url: URL, generation: UInt64) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return generation > (revokedThrough[url] ?? 0)
    }
}
