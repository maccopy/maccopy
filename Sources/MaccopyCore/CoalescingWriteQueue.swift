import Foundation

public struct CoalescingWriteQueue<Payload> {
    public private(set) var latestGeneration: UInt64 = 0
    private var pending: (generation: UInt64, payload: Payload)?

    public init() {}

    public var hasPending: Bool { pending != nil }

    @discardableResult
    public mutating func offer(_ payload: Payload, generation: UInt64) -> Bool {
        guard generation > latestGeneration else { return false }
        latestGeneration = generation
        pending = (generation, payload)
        return true
    }

    public mutating func takeIfLatest(_ generation: UInt64) -> Payload? {
        guard let current = pending, current.generation == generation else { return nil }
        pending = nil
        return current.payload
    }

    public mutating func takePending() -> Payload? {
        defer { pending = nil }
        return pending?.payload
    }
}
