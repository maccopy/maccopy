import Foundation

public actor DebouncedFileWriter {
    public typealias Write = @Sendable (Data, URL) throws -> Void
    public typealias ErrorHandler = @Sendable (URL, Error) -> Void

    private let delay: Duration
    private let write: Write
    private let onError: ErrorHandler
    private let gate: WriteGate
    private var queues: [URL: CoalescingWriteQueue<Data>] = [:]

    public init(
        delay: Duration,
        write: @escaping Write = { data, url in try SecureFileStore.writeAtomically(data, to: url) },
        onError: @escaping ErrorHandler = { _, _ in },
        gate: WriteGate = WriteGate()
    ) {
        self.delay = delay
        self.write = write
        self.onError = onError
        self.gate = gate
    }

    public func schedule(_ data: Data, to url: URL, generation: UInt64) {
        guard gate.allows(url, generation: generation) else { return }
        var queue = queues[url] ?? CoalescingWriteQueue<Data>()
        guard queue.offer(data, generation: generation) else { return }
        queues[url] = queue
        let delay = delay
        Task {
            try? await Task.sleep(for: delay)
            self.flushIfLatest(url: url, generation: generation)
        }
    }

    public func revoke(_ url: URL, through generation: UInt64) {
        gate.revoke(url, through: generation)
        queues[url]?.discardPending(through: generation)
    }

    public func flush() {
        for url in queues.keys {
            guard let pending = queues[url]?.takePendingWithGeneration() else { continue }
            perform(pending.payload, url, generation: pending.generation)
        }
    }

    private func flushIfLatest(url: URL, generation: UInt64) {
        guard let data = queues[url]?.takeIfLatest(generation) else { return }
        perform(data, url, generation: generation)
    }

    private func perform(_ data: Data, _ url: URL, generation: UInt64) {
        guard gate.allows(url, generation: generation) else { return }
        do {
            try write(data, url)
        } catch {
            onError(url, error)
        }
    }
}
