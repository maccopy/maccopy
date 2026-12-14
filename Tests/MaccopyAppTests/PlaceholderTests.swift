import XCTest
@testable import MaccopyApp

final class PlaceholderTests: XCTestCase {
    func testModuleLoads() {
        XCTAssertEqual(KeyCombo.default.displayString, "⇧⌘V")
    }
}
