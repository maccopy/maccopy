import XCTest
@testable import MaccopyCore

final class PopoverMetricsTests: XCTestCase {
    func testFixedPopoverSize() {
        XCTAssertEqual(PopoverMetrics.width, 400)
        XCTAssertEqual(PopoverMetrics.height, 540)
    }

    func testTextScaleClampsToSupportedRange() {
        XCTAssertEqual(TextScale(pointSize: 8).pointSize, 11)
        XCTAssertEqual(TextScale(pointSize: 40).pointSize, 20)
        XCTAssertEqual(TextScale.standard.factor, 1)
    }

    func testRowHeightGrowsWithTextButNeverShrinksBelowDensityMinimum() {
        XCTAssertEqual(PopoverMetrics.minimumRowHeight(density: .comfortable, scale: .standard), 36)
        XCTAssertEqual(PopoverMetrics.minimumRowHeight(density: .compact, scale: .standard), 28)
        XCTAssertEqual(PopoverMetrics.minimumRowHeight(density: .comfortable, scale: TextScale(pointSize: 11)), 36)
        XCTAssertEqual(PopoverMetrics.minimumRowHeight(density: .comfortable, scale: TextScale(pointSize: 19.5)), 54)
    }
}
