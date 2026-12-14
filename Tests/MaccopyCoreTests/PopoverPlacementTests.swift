import XCTest
@testable import MaccopyCore

final class PopoverPlacementTests: XCTestCase {
    private let primary = ScreenGeometry(
        frame: CGRect(x: 0, y: 0, width: 1920, height: 1080),
        visibleFrame: CGRect(x: 0, y: 67, width: 1920, height: 983)
    )
    private let portraitLeft = ScreenGeometry(
        frame: CGRect(x: -768, y: -202, width: 768, height: 1366),
        visibleFrame: CGRect(x: -768, y: -202, width: 768, height: 1336)
    )
    private let largerRight = ScreenGeometry(
        frame: CGRect(x: 1920, y: 0, width: 2560, height: 1440),
        visibleFrame: CGRect(x: 1920, y: 0, width: 2560, height: 1415)
    )
    private let above = ScreenGeometry(
        frame: CGRect(x: 0, y: 1080, width: 1920, height: 1080),
        visibleFrame: CGRect(x: 0, y: 1080, width: 1920, height: 1055)
    )
    private let below = ScreenGeometry(
        frame: CGRect(x: 240, y: -900, width: 1440, height: 900),
        visibleFrame: CGRect(x: 240, y: -900, width: 1440, height: 875)
    )
    private let primaryWithLeftDock = ScreenGeometry(
        frame: CGRect(x: 0, y: 0, width: 1920, height: 1080),
        visibleFrame: CGRect(x: 80, y: 0, width: 1840, height: 1050)
    )
    private let iconOnPrimary = CGRect(x: 1300, y: 1050, width: 30, height: 30)

    private func anchor(
        _ trigger: PopoverTrigger,
        cursor: CGPoint,
        icon: CGRect?,
        screens: [ScreenGeometry]
    ) -> CGPoint? {
        PopoverPlacement.anchorPoint(trigger: trigger, cursor: cursor, statusItemFrame: icon, screens: screens)
    }

    func testStatusItemClickAnchorsUnderTheIcon() {
        let point = anchor(.statusItem, cursor: CGPoint(x: 1320, y: 1065), icon: iconOnPrimary, screens: [primary])
        XCTAssertEqual(point, CGPoint(x: 1315, y: 1050))
    }

    func testShortcutWithCursorOnTheIconScreenAnchorsUnderTheIcon() {
        let point = anchor(.shortcut, cursor: CGPoint(x: 100, y: 500), icon: iconOnPrimary, screens: [portraitLeft, primary])
        XCTAssertEqual(point, CGPoint(x: 1315, y: 1050))
    }

    func testIconParkedOffScreenFallsBackToTheTopRightOfTheCursorScreen() {
        let parked = CGRect(x: -616, y: 1164, width: 63, height: 30)
        let point = anchor(.shortcut, cursor: CGPoint(x: 700, y: 150), icon: parked, screens: [primary, portraitLeft])
        XCTAssertEqual(point, CGPoint(x: 1896, y: 1050))
    }

    func testStatusItemClickWithUnusableIconFrameAnchorsAtTheCursor() {
        let parked = CGRect(x: 1304, y: 1112, width: 63, height: 30)
        let point = anchor(.statusItem, cursor: CGPoint(x: -300, y: 1120), icon: parked, screens: [primary, portraitLeft])
        XCTAssertEqual(point, CGPoint(x: -300, y: 1134))
    }

    func testShortcutOnAnotherScreenKeepsTheIconDistanceFromTheRightEdge() {
        let point = anchor(.shortcut, cursor: CGPoint(x: -400, y: 300), icon: iconOnPrimary, screens: [primary, portraitLeft])
        XCTAssertEqual(point, CGPoint(x: -605, y: 1134))
    }

    func testMirroredIconPositionStaysInsideANarrowerScreen() {
        let farFromTheRight = CGRect(x: 500, y: 1050, width: 30, height: 30)
        let point = anchor(.shortcut, cursor: CGPoint(x: -400, y: 300), icon: farFromTheRight, screens: [primary, portraitLeft])
        XCTAssertEqual(point, CGPoint(x: -744, y: 1134))
    }

    func testScreenToTheRightWithHigherResolution() {
        let point = anchor(.shortcut, cursor: CGPoint(x: 3000, y: 700), icon: iconOnPrimary, screens: [primary, largerRight])
        XCTAssertEqual(point, CGPoint(x: 3875, y: 1415))
    }

    func testIconParkedInsideTheScreenAboveIsIgnored() {
        let parkedAbovePrimary = CGRect(x: 1304, y: 1112, width: 63, height: 30)
        let point = anchor(.shortcut, cursor: CGPoint(x: 900, y: 1600), icon: parkedAbovePrimary, screens: [primary, above])
        XCTAssertEqual(point, CGPoint(x: 1896, y: 2135))
    }

    func testScreenBelow() {
        let point = anchor(.shortcut, cursor: CGPoint(x: 900, y: -400), icon: nil, screens: [primary, below])
        XCTAssertEqual(point, CGPoint(x: 1656, y: -25))
    }

    func testClickNextToASideDockStaysInsideTheVisibleFrame() {
        let point = anchor(.statusItem, cursor: CGPoint(x: 10, y: 1065), icon: nil, screens: [primaryWithLeftDock])
        XCTAssertEqual(point, CGPoint(x: 104, y: 1050))
    }

    func testCursorOnTheTopPixelRowOfStackedScreensBelongsToTheLowerOne() {
        let point = anchor(.shortcut, cursor: CGPoint(x: 900, y: 1080), icon: nil, screens: [above, primary])
        XCTAssertEqual(point, CGPoint(x: 1896, y: 1050))
    }

    func testCursorOnTheLeftmostPixelColumnBelongsToThatScreen() {
        let point = anchor(.shortcut, cursor: CGPoint(x: -768, y: 888), icon: nil, screens: [primary, portraitLeft])
        XCTAssertEqual(point, CGPoint(x: -24, y: 1134))
    }

    func testCursorOutsideEveryScreenUsesTheNearestOne() {
        let point = anchor(.shortcut, cursor: CGPoint(x: -900, y: 0), icon: nil, screens: [primary, portraitLeft])
        XCTAssertEqual(point, CGPoint(x: -24, y: 1134))
    }

    func testWithoutScreensThereIsNoAnchor() {
        XCTAssertNil(anchor(.shortcut, cursor: .zero, icon: iconOnPrimary, screens: []))
    }
}
