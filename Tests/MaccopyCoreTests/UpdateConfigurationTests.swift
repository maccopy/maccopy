import XCTest
import MaccopyCore

final class UpdateConfigurationTests: XCTestCase {
    private let validFeed = "https://github.com/maccopy/maccopy/releases/latest/download/appcast.xml"
    private let validKey = Data(repeating: 7, count: 32).base64EncodedString()

    private func info(feed: Any? = nil, key: Any? = nil) -> [String: Any] {
        var dictionary: [String: Any] = ["CFBundleShortVersionString": "1.3.0"]
        dictionary[UpdateConfiguration.feedURLKey] = feed
        dictionary[UpdateConfiguration.publicKeyKey] = key
        return dictionary
    }

    func testEnabledWithHTTPSFeedAndValidKey() {
        let availability = UpdateConfiguration.availability(infoDictionary: info(feed: validFeed, key: validKey))
        XCTAssertEqual(availability, .enabled)
        XCTAssertTrue(availability.isEnabled)
    }

    func testMissingInfoDictionaryDisablesUpdates() {
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: nil), .disabled(.missingFeedURL))
    }

    func testMissingFeedURLDisablesUpdates() {
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: info(key: validKey)), .disabled(.missingFeedURL))
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: info(feed: "  ", key: validKey)), .disabled(.missingFeedURL))
    }

    func testNonStringFeedURLDisablesUpdates() {
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: info(feed: 42, key: validKey)), .disabled(.missingFeedURL))
    }

    func testPlainHTTPFeedIsRejected() {
        let availability = UpdateConfiguration.availability(infoDictionary: info(feed: "http://example.com/appcast.xml", key: validKey))
        XCTAssertEqual(availability, .disabled(.insecureFeedURL))
    }

    func testFeedWithoutHostIsRejected() {
        let availability = UpdateConfiguration.availability(infoDictionary: info(feed: "https:///appcast.xml", key: validKey))
        XCTAssertEqual(availability, .disabled(.insecureFeedURL))
    }

    func testFileFeedIsRejected() {
        let availability = UpdateConfiguration.availability(infoDictionary: info(feed: "file:///tmp/appcast.xml", key: validKey))
        XCTAssertEqual(availability, .disabled(.insecureFeedURL))
    }

    func testMissingPublicKeyDisablesUpdates() {
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: info(feed: validFeed)), .disabled(.missingPublicKey))
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: info(feed: validFeed, key: "")), .disabled(.missingPublicKey))
    }

    func testPlaceholderPublicKeyDisablesUpdates() {
        let availability = UpdateConfiguration.availability(
            infoDictionary: info(feed: validFeed, key: UpdateConfiguration.publicKeyPlaceholder)
        )
        XCTAssertEqual(availability, .disabled(.placeholderPublicKey))
    }

    func testPublicKeyThatIsNotBase64IsRejected() {
        let availability = UpdateConfiguration.availability(infoDictionary: info(feed: validFeed, key: "not base64 !!"))
        XCTAssertEqual(availability, .disabled(.invalidPublicKey))
    }

    func testPublicKeyWithWrongLengthIsRejected() {
        let shortKey = Data(repeating: 1, count: 16).base64EncodedString()
        let longKey = Data(repeating: 1, count: 64).base64EncodedString()
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: info(feed: validFeed, key: shortKey)), .disabled(.invalidPublicKey))
        XCTAssertEqual(UpdateConfiguration.availability(infoDictionary: info(feed: validFeed, key: longKey)), .disabled(.invalidPublicKey))
    }

    func testPublicKeyIsTrimmedBeforeValidation() {
        let availability = UpdateConfiguration.availability(infoDictionary: info(feed: validFeed, key: "  \(validKey)\n"))
        XCTAssertEqual(availability, .enabled)
    }

    func testEveryDisabledReasonHasAUserFacingMessage() {
        for reason in UpdateDisabledReason.allCases {
            XCTAssertFalse(reason.message.isEmpty)
        }
    }

    func testAppVersionReadsShortVersionString() {
        XCTAssertEqual(AppVersion.display(infoDictionary: ["CFBundleShortVersionString": "1.3.0"]), "1.3.0")
    }

    func testAppVersionFallsBackWhenMissing() {
        XCTAssertEqual(AppVersion.display(infoDictionary: nil), AppVersion.developmentBuild)
        XCTAssertEqual(AppVersion.display(infoDictionary: ["CFBundleShortVersionString": ""]), AppVersion.developmentBuild)
    }
}
