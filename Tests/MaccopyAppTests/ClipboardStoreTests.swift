import MaccopyCore
import XCTest
@testable import MaccopyApp

@MainActor
final class ClipboardStoreTests: XCTestCase {
    func testStoreWritesPrivateHistoryOnlyToTheInjectedDirectory() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        let store = environment.makeStore()

        store.addText("first")
        store.addText("second")
        store.flushPendingWrites()

        let historyURL = environment.supportDirectory.appendingPathComponent("history.json")
        let permissions = try FileManager.default.attributesOfItem(atPath: historyURL.path)[.posixPermissions] as? Int
        XCTAssertEqual(permissions, 0o600)

        let reloaded = environment.makeStore()
        XCTAssertEqual(reloaded.entries.compactMap(\.text), ["second", "first"])
    }

    func testClearKeepsPinnedItems() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        let store = environment.makeStore()
        store.addText("keep me")
        store.addText("drop me")
        let keep = try XCTUnwrap(store.entries.first { $0.text == "keep me" })

        store.togglePin(keep)
        store.clear()

        XCTAssertEqual(store.entries.compactMap(\.text), ["keep me"])
        XCTAssertTrue(store.entries[0].isPinned)

        store.delete(store.entries[0])
        XCTAssertTrue(store.entries.isEmpty)
    }

    func testHistoryRespectsTheConfiguredLimit() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        environment.preferences.maxHistory = 10
        let store = environment.makeStore()

        for index in 0..<15 {
            store.addText("item \(index)")
        }

        XCTAssertEqual(store.entries.count, 10)
        XCTAssertEqual(store.entries.first?.text, "item 14")
    }

    func testSearchFiltersByQuery() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        let store = environment.makeStore()
        store.addText("alpha")
        store.addText("beta")

        store.searchQuery = "alp"

        XCTAssertEqual(store.filtered.compactMap(\.text), ["alpha"])
    }

    func testPasteForwardsTheEntry() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        let store = environment.makeStore()
        store.addText("hello")
        var pasted: ClipboardEntry?
        store.onPaste = { pasted = $0 }

        store.paste(store.entries[0])

        XCTAssertEqual(pasted?.text, "hello")
    }
}
