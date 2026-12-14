import XCTest
import MaccopyCore

final class CoalescingWriteQueueTests: XCTestCase {
    func testKeepsOnlyLatestPayload() {
        var queue = CoalescingWriteQueue<String>()
        queue.offer("a", generation: 1)
        queue.offer("b", generation: 2)
        queue.offer("c", generation: 3)
        XCTAssertNil(queue.takeIfLatest(1))
        XCTAssertNil(queue.takeIfLatest(2))
        XCTAssertEqual(queue.takeIfLatest(3), "c")
        XCTAssertFalse(queue.hasPending)
    }

    func testRejectsStaleOrRepeatedGenerations() {
        var queue = CoalescingWriteQueue<String>()
        XCTAssertTrue(queue.offer("new", generation: 5))
        XCTAssertFalse(queue.offer("old", generation: 4))
        XCTAssertFalse(queue.offer("same", generation: 5))
        XCTAssertEqual(queue.latestGeneration, 5)
        XCTAssertEqual(queue.takePending(), "new")
    }

    func testStaleSnapshotCannotFollowAWrittenNewerOne() {
        var queue = CoalescingWriteQueue<String>()
        queue.offer("v2", generation: 2)
        XCTAssertEqual(queue.takeIfLatest(2), "v2")
        XCTAssertFalse(queue.offer("v1", generation: 1))
        XCTAssertNil(queue.takePending())
    }

    func testTakePendingEmptiesQueue() {
        var queue = CoalescingWriteQueue<Int>()
        XCTAssertNil(queue.takePending())
        queue.offer(7, generation: 1)
        XCTAssertEqual(queue.takePending(), 7)
        XCTAssertNil(queue.takePending())
        XCTAssertNil(queue.takeIfLatest(1))
    }
}
