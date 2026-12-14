import XCTest
@testable import MaccopyCore

final class PreferencesMigrationTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "MaccopyMigrationTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testRemovesRetiredAppearanceSettings() {
        for key in PreferenceKeys.removedInVersion2 { defaults.set(1, forKey: key) }
        PreferencesMigration.migrate(defaults)
        for key in PreferenceKeys.removedInVersion2 {
            XCTAssertNil(defaults.object(forKey: key), key)
        }
    }

    func testKeepsGlassEffectChoice() {
        defaults.set(false, forKey: PreferenceKeys.useGlassEffect)
        PreferencesMigration.migrate(defaults)
        XCTAssertEqual(defaults.object(forKey: PreferenceKeys.useGlassEffect) as? Bool, false)
    }

    func testKeepsExplicitThemeAndDropsUnknownTheme() {
        defaults.set("light", forKey: PreferenceKeys.appearanceMode)
        PreferencesMigration.migrate(defaults)
        XCTAssertEqual(ThemePreference(storedValue: defaults.string(forKey: PreferenceKeys.appearanceMode)), .light)

        let other = UserDefaults(suiteName: suiteName + "-other")!
        other.set("sepia", forKey: PreferenceKeys.appearanceMode)
        PreferencesMigration.migrate(other)
        XCTAssertNil(other.string(forKey: PreferenceKeys.appearanceMode))
        other.removePersistentDomain(forName: suiteName + "-other")
    }

    func testMissingThemeMeansSystem() {
        XCTAssertEqual(ThemePreference(storedValue: nil), .system)
        XCTAssertEqual(ThemePreference(storedValue: "dark"), .dark)
    }

    func testSpaciousDensityBecomesComfortable() {
        defaults.set("spacious", forKey: PreferenceKeys.rowDensity)
        PreferencesMigration.migrate(defaults)
        XCTAssertEqual(defaults.string(forKey: PreferenceKeys.rowDensity), "comfortable")
        XCTAssertEqual(RowDensityPreference(storedValue: "compact"), .compact)
    }

    func testLegacyDefaultFontSizeIsDroppedButCustomSizeKept() {
        defaults.set(12.0, forKey: PreferenceKeys.itemFontSize)
        PreferencesMigration.migrate(defaults)
        XCTAssertNil(defaults.object(forKey: PreferenceKeys.itemFontSize))

        defaults.removeObject(forKey: PreferenceKeys.schemaVersion)
        defaults.set(16.0, forKey: PreferenceKeys.itemFontSize)
        PreferencesMigration.migrate(defaults)
        XCTAssertEqual(defaults.double(forKey: PreferenceKeys.itemFontSize), 16)

        defaults.removeObject(forKey: PreferenceKeys.schemaVersion)
        defaults.set(10.0, forKey: PreferenceKeys.itemFontSize)
        PreferencesMigration.migrate(defaults)
        XCTAssertNil(defaults.object(forKey: PreferenceKeys.itemFontSize))
    }

    func testRunsOnlyOnce() {
        PreferencesMigration.migrate(defaults)
        defaults.set(480.0, forKey: "popoverWidth")
        PreferencesMigration.migrate(defaults)
        XCTAssertEqual(defaults.double(forKey: "popoverWidth"), 480)
        XCTAssertEqual(defaults.integer(forKey: PreferenceKeys.schemaVersion), PreferencesMigration.currentVersion)
    }

    func testFreshInstallGetsCurrentVersionWithoutDefaultsWritten() {
        PreferencesMigration.migrate(defaults)
        XCTAssertNil(defaults.object(forKey: PreferenceKeys.appearanceMode))
        XCTAssertNil(defaults.object(forKey: PreferenceKeys.rowDensity))
    }
}
