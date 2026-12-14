import XCTest
import MaccopyCore

final class DebouncedFileWriterTests: XCTestCase {
    private let history = URL(fileURLWithPath: "/tmp/maccopy-test/history.json")
    private let mirror = URL(fileURLWithPath: "/tmp/maccopy-test/mirror.json")

    private func makeWriter(_ recorder: WriteRecorder, delay: Duration = .milliseconds(30)) -> DebouncedFileWriter {
        DebouncedFileWriter(delay: delay, write: { data, url in recorder.record(data, url) })
    }

    func testBurstOfChangesProducesSingleWriteOfLatestSnapshot() async throws {
        let recorder = WriteRecorder()
        let writer = makeWriter(recorder)
        for generation in 1...10 {
            await writer.schedule(payload("v\(generation)"), to: history, generation: UInt64(generation))
        }
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(recorder.payloads(for: history), ["v10"])
    }

    func testOutOfOrderArrivalNeverWritesOlderSnapshot() async throws {
        let recorder = WriteRecorder()
        let writer = makeWriter(recorder)
        await writer.schedule(payload("v3"), to: history, generation: 3)
        await writer.schedule(payload("v1"), to: history, generation: 1)
        await writer.schedule(payload("v2"), to: history, generation: 2)
        try await Task.sleep(for: .milliseconds(150))
        await writer.schedule(payload("v2-late"), to: history, generation: 2)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(recorder.payloads(for: history), ["v3"])
    }

    func testSeparatedChangesAreWrittenInOrder() async throws {
        let recorder = WriteRecorder()
        let writer = makeWriter(recorder)
        await writer.schedule(payload("first"), to: history, generation: 1)
        try await Task.sleep(for: .milliseconds(150))
        await writer.schedule(payload("second"), to: history, generation: 2)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(recorder.payloads(for: history), ["first", "second"])
    }

    func testFlushWritesPendingImmediatelyAndOnlyOnce() async throws {
        let recorder = WriteRecorder()
        let writer = makeWriter(recorder, delay: .seconds(60))
        await writer.schedule(payload("a"), to: history, generation: 1)
        await writer.schedule(payload("m"), to: mirror, generation: 2)
        await writer.flush()
        XCTAssertEqual(recorder.payloads(for: history), ["a"])
        XCTAssertEqual(recorder.payloads(for: mirror), ["m"])
        await writer.flush()
        XCTAssertEqual(recorder.writes.count, 2)
    }

    func testDestinationsAreDebouncedIndependently() async throws {
        let recorder = WriteRecorder()
        let writer = makeWriter(recorder)
        await writer.schedule(payload("h1"), to: history, generation: 1)
        await writer.schedule(payload("m2"), to: mirror, generation: 2)
        await writer.schedule(payload("h3"), to: history, generation: 3)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(recorder.payloads(for: history), ["h3"])
        XCTAssertEqual(recorder.payloads(for: mirror), ["m2"])
    }

    func testWriteErrorsAreReported() async throws {
        let failures = WriteRecorder()
        let writer = DebouncedFileWriter(
            delay: .milliseconds(10),
            write: { _, _ in throw CocoaError(.fileWriteNoPermission) },
            onError: { url, _ in failures.record(Data(), url) }
        )
        await writer.schedule(payload("x"), to: history, generation: 1)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(failures.writes.map(\.0), [history])
    }
}
