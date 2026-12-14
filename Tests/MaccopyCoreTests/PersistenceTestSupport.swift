import Foundation
import XCTest

final class WriteRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [(URL, String)] = []

    func record(_ data: Data, _ url: URL) {
        lock.lock()
        recorded.append((url, String(decoding: data, as: UTF8.self)))
        lock.unlock()
    }

    var writes: [(URL, String)] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    func payloads(for url: URL) -> [String] {
        writes.filter { $0.0 == url }.map(\.1)
    }
}

func makeTemporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("MaccopyTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

func payload(_ text: String) -> Data {
    Data(text.utf8)
}
