import XCTest
import MaccopyCore

final class OrphanCleanupSymlinkTests: XCTestCase {
    private var root: URL!
    private var outside: URL!

    override func setUpWithError() throws {
        root = try makeTemporaryDirectory()
        outside = try makeTemporaryDirectory()
        try Data("keep me".utf8).write(to: outside.appendingPathComponent("unrelated.txt"))
        let nested = outside.appendingPathComponent("nested", isDirectory: true)
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        try Data("deep".utf8).write(to: nested.appendingPathComponent("inner.txt"))
        try Data("png".utf8).write(to: outside.appendingPathComponent("\(UUID().uuidString).png"))
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
        try? FileManager.default.removeItem(at: outside)
    }

    private func assertOutsideIntact(file: StaticString = #filePath, line: UInt = #line) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: outside.path)) ?? []
        XCTAssertEqual(names.count, 3, "external folder changed: \(names)", file: file, line: line)
        XCTAssertTrue(FileManager.default.fileExists(atPath: outside.appendingPathComponent("unrelated.txt").path), file: file, line: line)
        XCTAssertTrue(FileManager.default.fileExists(atPath: outside.appendingPathComponent("nested/inner.txt").path), file: file, line: line)
    }

    func testSymlinkedImagesRootIsRejectedAndExternalFilesSurvive() throws {
        let images = root.appendingPathComponent("images")
        try FileManager.default.createSymbolicLink(at: images, withDestinationURL: outside)
        XCTAssertThrowsError(try ImageStorage.removeOrphanedFiles(in: images, keeping: [], under: root))
        assertOutsideIntact()
    }

    func testSymlinkedIntermediateComponentIsRejected() throws {
        let maccopy = root.appendingPathComponent("Maccopy")
        try FileManager.default.createSymbolicLink(at: maccopy, withDestinationURL: outside)
        let images = maccopy.appendingPathComponent("nested", isDirectory: true)
        XCTAssertThrowsError(try ImageStorage.removeOrphanedFiles(in: images, keeping: [], under: root))
        assertOutsideIntact()
    }

    func testCleanupOnlyRemovesRegularAppOwnedFiles() throws {
        let images = root.appendingPathComponent("images", isDirectory: true)
        try SecureFileStore.ensurePrivateDirectory(images)
        let hash = String(repeating: "c", count: 64)
        let legacy = "\(UUID().uuidString).png"
        for name in ["\(hash)-thumb.png", "\(hash).jpg", legacy, "notes.txt", "photo.png"] {
            try Data(name.utf8).write(to: images.appendingPathComponent(name))
        }
        try FileManager.default.createDirectory(
            at: images.appendingPathComponent("\(String(repeating: "d", count: 64)).png"),
            withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: images.appendingPathComponent("\(String(repeating: "e", count: 64)).png"),
            withDestinationURL: outside.appendingPathComponent("unrelated.txt"))

        let removed = try ImageStorage.removeOrphanedFiles(in: images, keeping: [], under: root)

        XCTAssertEqual(Set(removed), ["\(hash)-thumb.png", "\(hash).jpg", legacy])
        let left = Set(try FileManager.default.contentsOfDirectory(atPath: images.path))
        XCTAssertTrue(left.isSuperset(of: ["notes.txt", "photo.png"]))
        XCTAssertTrue(left.contains("\(String(repeating: "d", count: 64)).png"))
        XCTAssertTrue(left.contains("\(String(repeating: "e", count: 64)).png"))
        assertOutsideIntact()
    }

    func testEnsurePrivateDirectoryRejectsSymlinkedDirectory() throws {
        let images = root.appendingPathComponent("images")
        try FileManager.default.createSymbolicLink(at: images, withDestinationURL: outside)
        XCTAssertThrowsError(try SecureFileStore.ensurePrivateDirectory(images))
        XCTAssertThrowsError(try SecureFileStore.writeAtomically(Data("x".utf8), to: images.appendingPathComponent("a.png")))
        assertOutsideIntact()
    }
}

final class CorruptHistoryRecoveryTests: XCTestCase {
    private var support: URL!
    private var images: URL!
    private var history: URL!

    override func setUpWithError() throws {
        support = try makeTemporaryDirectory()
        images = support.appendingPathComponent("images", isDirectory: true)
        history = support.appendingPathComponent("history.json")
        try SecureFileStore.ensurePrivateDirectory(images)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: support)
    }

    func testImagesReferencedByCorruptBackupSurviveTwoLaunches() throws {
        let hash = String(repeating: "a", count: 64)
        let thumbnail = "\(hash)-thumb.png"
        let original = "\(hash).png"
        let legacy = "\(UUID().uuidString).png"
        for name in [thumbnail, original, legacy] {
            try SecureFileStore.writeAtomically(Data(name.utf8), to: images.appendingPathComponent(name))
        }
        let entries = [
            ClipboardEntry.makeImage(
                thumbnailFileName: thumbnail, originalFileName: original,
                originalType: ImageFormat.png, contentHash: hash),
            ClipboardEntry.makeImage(fileName: legacy),
        ]
        var json = try JSONEncoder().encode(entries)
        json.removeLast()
        try json.write(to: history)

        let firstLaunch = HistoryStartup.run(historyURL: history, imagesDirectory: images, trustedRoot: support)
        guard case .corrupt = firstLaunch.loadResult else { return XCTFail("expected corrupt, got \(firstLaunch.loadResult)") }

        try SecureFileStore.writeAtomically(JSONEncoder().encode([ClipboardEntry.makeText("new")]), to: history)

        let secondLaunch = HistoryStartup.run(historyURL: history, imagesDirectory: images, trustedRoot: support)
        guard case .loaded = secondLaunch.loadResult else { return XCTFail("expected loaded, got \(secondLaunch.loadResult)") }

        XCTAssertEqual(secondLaunch.removedOrphans, [])
        for name in [thumbnail, original, legacy] {
            XCTAssertTrue(FileManager.default.fileExists(atPath: images.appendingPathComponent(name).path), name)
        }
    }

    func testRealOrphansAreStillCollectedWhenBackupDoesNotReferenceThem() throws {
        let kept = "\(String(repeating: "a", count: 64))-thumb.png"
        let orphan = "\(String(repeating: "b", count: 64))-thumb.png"
        for name in [kept, orphan] {
            try SecureFileStore.writeAtomically(Data(name.utf8), to: images.appendingPathComponent(name))
        }
        try Data(#"[{"imageFileName":"\#(kept)""#.utf8).write(to: history)
        _ = HistoryStartup.run(historyURL: history, imagesDirectory: images, trustedRoot: support)
        try SecureFileStore.writeAtomically(JSONEncoder().encode([ClipboardEntry]()), to: history)

        let second = HistoryStartup.run(historyURL: history, imagesDirectory: images, trustedRoot: support)

        XCTAssertEqual(second.removedOrphans, [orphan])
        XCTAssertTrue(FileManager.default.fileExists(atPath: images.appendingPathComponent(kept).path))
    }
}

final class UnicodeIncrementalSearchTests: XCTestCase {
    func testTypingSThenSSMatchesReferenceFilter() {
        let entries = [ClipboardEntry.makeText("Fuß"), .makeText("mass"), .makeText("other")]
        let cache = HistoryFilterCache()
        for query in ["s", "ss", "s", "ß", "fus", "fuss", "Fuss"] {
            XCTAssertEqual(
                cache.filtered(entries, revision: 1, query: query).map(\.text),
                ClipboardHistory.filtered(entries, matching: query).map(\.text),
                query
            )
        }
    }

    func testLigatureExpansionMatchesReferenceFilter() {
        let entries = [ClipboardEntry.makeText("ﬁle"), .makeText("plain")]
        let cache = HistoryFilterCache()
        for query in ["f", "fi", "fil", "file"] {
            XCTAssertEqual(
                cache.filtered(entries, revision: 7, query: query).map(\.text),
                ClipboardHistory.filtered(entries, matching: query).map(\.text),
                query
            )
        }
    }
}

final class ICloudRevocationTests: XCTestCase {
    private let cloud = URL(fileURLWithPath: "/tmp/maccopy-test/cloud/history.json")
    private let local = URL(fileURLWithPath: "/tmp/maccopy-test/local/history.json")

    private func makeWriter(_ recorder: WriteRecorder, gate: WriteGate, delay: Duration = .milliseconds(30)) -> DebouncedFileWriter {
        DebouncedFileWriter(delay: delay, write: { data, url in recorder.record(data, url) }, gate: gate)
    }

    func testTimerDoesNotWriteSnapshotRevokedBeforeDebounce() async throws {
        let recorder = WriteRecorder()
        let gate = WriteGate()
        let writer = makeWriter(recorder, gate: gate)
        await writer.schedule(payload("secret"), to: cloud, generation: 1)
        await writer.schedule(payload("local"), to: local, generation: 2)
        gate.revoke(cloud, through: 2)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(recorder.payloads(for: cloud), [])
        XCTAssertEqual(recorder.payloads(for: local), ["local"])
    }

    func testFlushAfterRevokeDoesNotWriteCloudSnapshot() async throws {
        let recorder = WriteRecorder()
        let gate = WriteGate()
        let writer = makeWriter(recorder, gate: gate, delay: .seconds(60))
        await writer.schedule(payload("secret"), to: cloud, generation: 1)
        gate.revoke(cloud, through: 1)
        await writer.flush()
        XCTAssertEqual(recorder.payloads(for: cloud), [])
    }

    func testStaleScheduleArrivingAfterRevokeIsDropped() async throws {
        let recorder = WriteRecorder()
        let gate = WriteGate()
        let writer = makeWriter(recorder, gate: gate)
        gate.revoke(cloud, through: 5)
        await writer.schedule(payload("created before toggle"), to: cloud, generation: 4)
        await writer.flush()
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(recorder.payloads(for: cloud), [])
    }

    func testWritesResumeForNewSnapshotsAfterReEnabling() async throws {
        let recorder = WriteRecorder()
        let gate = WriteGate()
        let writer = makeWriter(recorder, gate: gate)
        await writer.schedule(payload("old"), to: cloud, generation: 1)
        gate.revoke(cloud, through: 1)
        await writer.revoke(cloud, through: 1)
        await writer.schedule(payload("new"), to: cloud, generation: 2)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(recorder.payloads(for: cloud), ["new"])
    }

    func testRevokeDoesNotDeleteExistingCopy() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("history.json")
        try SecureFileStore.writeAtomically(payload("previous"), to: file)
        WriteGate().revoke(file, through: 1)
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "previous")
    }
}
