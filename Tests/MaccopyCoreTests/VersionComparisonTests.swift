import XCTest
import MaccopyCore

final class VersionComparisonTests: XCTestCase {
    func testNewerPatchMinorAndMajor() {
        XCTAssertTrue(VersionComparison.isNewer("v1.2.1", than: "1.2.0"))
        XCTAssertTrue(VersionComparison.isNewer("v1.3.0", than: "1.2.0"))
        XCTAssertTrue(VersionComparison.isNewer("2.0.0", than: "1.9.9"))
    }

    func testComparesNumericallyNotLexically() {
        XCTAssertTrue(VersionComparison.isNewer("v1.10.0", than: "1.9.0"))
        XCTAssertFalse(VersionComparison.isNewer("v1.9.0", than: "1.10.0"))
    }

    func testSameOrOlderIsNotNewer() {
        XCTAssertFalse(VersionComparison.isNewer("v1.2.0", than: "1.2.0"))
        XCTAssertFalse(VersionComparison.isNewer("v1.1.9", than: "1.2.0"))
    }

    func testNormalizedStripsVPrefix() {
        XCTAssertEqual(VersionComparison.normalized("v1.2.0"), "1.2.0")
        XCTAssertEqual(VersionComparison.normalized("1.2.0"), "1.2.0")
    }
}
