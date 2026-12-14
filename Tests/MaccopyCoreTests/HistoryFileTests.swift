import XCTest
import MaccopyCore

final class HistoryFileTests: XCTestCase {
    private var root: URL!
    private var file: URL!
    private let now = Date(timeIntervalSince1970: 1_797_212_700)

    override func setUpWithError() throws {
        root = try makeTemporaryDirectory()
        file = root.appendingPathComponent("history.json")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func backups() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: root.path)
            .filter { $0.contains(".corrupt-") }
            .sorted()
    }

    func testMissingFileLoadsEmptyAndAllowsWrites() {
        let result = HistoryFile.load(from: file, now: now)
        guard case .missing = result else { return XCTFail("expected missing, got \(result)") }
        XCTAssertTrue(result.entries.isEmpty)
        XCTAssertTrue(result.allowsOverwrite)
    }

    func testValidFileLoadsEntries() throws {
        let entries = [ClipboardEntry.makeText("hello")]
        try JSONEncoder().encode(entries).write(to: file)
        let result = HistoryFile.load(from: file, now: now)
        XCTAssertEqual(result.entries.map(\.text), ["hello"])
        XCTAssertTrue(result.allowsOverwrite)
        XCTAssertEqual(try backups(), [])
    }

    func testCorruptFileIsBackedUpWithTimestampAndKeptIntact() throws {
        try payload("{ not json").write(to: file)
        let result = HistoryFile.load(from: file, now: now)
        guard case .corrupt(let backup, _) = result else { return XCTFail("expected corrupt, got \(result)") }
        XCTAssertEqual(backup.lastPathComponent, "history.corrupt-20261214-014500.json")
        XCTAssertEqual(try String(contentsOf: backup, encoding: .utf8), "{ not json")
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "{ not json")
        XCTAssertEqual(SecureFileStore.permissions(of: backup), 0o600)
        XCTAssertTrue(result.entries.isEmpty)
        XCTAssertTrue(result.allowsOverwrite)
    }

    func testEmptyFileCountsAsCorrupt() throws {
        try Data().write(to: file)
        guard case .corrupt = HistoryFile.load(from: file, now: now) else { return XCTFail("expected corrupt") }
        XCTAssertEqual(try backups().count, 1)
    }

    func testSecondCorruptionInSameSecondGetsNewBackupName() throws {
        try payload("bad 1").write(to: file)
        _ = HistoryFile.load(from: file, now: now)
        try payload("bad 2").write(to: file)
        _ = HistoryFile.load(from: file, now: now)
        XCTAssertEqual(
            try backups(),
            ["history.corrupt-20261214-014500-2.json", "history.corrupt-20261214-014500.json"]
        )
    }

    func testBackupFailureBlocksOverwrite() throws {
        try payload("bad").write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: root.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path) }
        let result = HistoryFile.load(from: file, now: now)
        guard case .corruptBackupFailed = result else { return XCTFail("expected corruptBackupFailed, got \(result)") }
        XCTAssertFalse(result.allowsOverwrite)
    }

    func testUnreadableFileBlocksOverwrite() throws {
        try FileManager.default.createDirectory(at: file, withIntermediateDirectories: true)
        let result = HistoryFile.load(from: file, now: now)
        guard case .unreadable = result else { return XCTFail("expected unreadable, got \(result)") }
        XCTAssertFalse(result.allowsOverwrite)
    }

    func testBackupNameSkipsTakenCandidates() {
        let taken: Set<String> = ["history.corrupt-20261214-014500.json", "history.corrupt-20261214-014500-2.json"]
        let url = HistoryFile.corruptBackupURL(for: file, now: now) { taken.contains($0.lastPathComponent) }
        XCTAssertEqual(url.lastPathComponent, "history.corrupt-20261214-014500-3.json")
        XCTAssertEqual(url.deletingLastPathComponent(), root)
    }
}
