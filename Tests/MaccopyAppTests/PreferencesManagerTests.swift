import MaccopyCore
import XCTest
@testable import MaccopyApp

@MainActor
final class PreferencesManagerTests: XCTestCase {
    func testFreshInstallFollowsSystemWithStandardMetrics() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        let preferences = environment.preferences

        XCTAssertEqual(preferences.theme, .system)
        XCTAssertNil(preferences.theme.colorScheme)
        XCTAssertNil(preferences.theme.nsAppearance)
        XCTAssertEqual(preferences.rowDensity, .comfortable)
        XCTAssertEqual(preferences.textSize, TextScale.basePointSize)
        XCTAssertTrue(preferences.useGlassEffect)
        XCTAssertFalse(preferences.linkPreviewsEnabled)
        XCTAssertEqual(preferences.maxHistory, PreferencesManager.defaultMaxHistory)
        XCTAssertEqual(preferences.hotkey, .default)
        XCTAssertEqual(environment.defaults.integer(forKey: PreferenceKeys.schemaVersion), PreferencesMigration.currentVersion)
    }

    func testExistingUserKeepsExplicitChoicesAndLosesRetiredSettings() throws {
        let environment = try TestEnvironment { defaults in
            defaults.set("dark", forKey: PreferenceKeys.appearanceMode)
            defaults.set("spacious", forKey: PreferenceKeys.rowDensity)
            defaults.set(16.0, forKey: PreferenceKeys.itemFontSize)
            defaults.set(false, forKey: PreferenceKeys.useGlassEffect)
            defaults.set(560.0, forKey: "popoverWidth")
            defaults.set("purple", forKey: "accentColorTheme")
            defaults.set(200, forKey: "maxHistory")
        }
        defer { environment.tearDown() }
        let preferences = environment.preferences

        XCTAssertEqual(preferences.theme, .dark)
        XCTAssertEqual(preferences.rowDensity, .comfortable)
        XCTAssertEqual(preferences.textSize, 16)
        XCTAssertFalse(preferences.useGlassEffect)
        XCTAssertEqual(preferences.maxHistory, 200)
        XCTAssertNil(environment.defaults.object(forKey: "popoverWidth"))
        XCTAssertNil(environment.defaults.object(forKey: "accentColorTheme"))
    }

    func testChangesArePersistedUnderTheirKeys() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        let preferences = environment.preferences

        preferences.theme = .light
        preferences.rowDensity = .compact
        preferences.textSize = 18
        preferences.useGlassEffect = false
        preferences.statusBarIconStyle = .scissors

        let reloaded = PreferencesManager(defaults: environment.defaults)
        XCTAssertEqual(reloaded.theme, .light)
        XCTAssertEqual(reloaded.rowDensity, .compact)
        XCTAssertEqual(reloaded.textSize, 18)
        XCTAssertFalse(reloaded.useGlassEffect)
        XCTAssertEqual(reloaded.statusBarIconStyle, .scissors)
        XCTAssertEqual(reloaded.textScale.factor, 18.0 / 13.0, accuracy: 0.0001)
    }

    func testExcludedAppsAreNormalizedAndValidated() throws {
        let environment = try TestEnvironment()
        defer { environment.tearDown() }
        let preferences = environment.preferences
        preferences.excludedAppBundleIdentifiers = []

        XCTAssertTrue(preferences.addExcludedApp("  com.example.Vault "))
        XCTAssertFalse(preferences.addExcludedApp("com.example.vault"))
        XCTAssertFalse(preferences.addExcludedApp("not a bundle id"))
        XCTAssertEqual(preferences.excludedAppBundleIdentifiers.count, 1)

        preferences.removeExcludedApp(preferences.excludedAppBundleIdentifiers[0])
        XCTAssertTrue(preferences.excludedAppBundleIdentifiers.isEmpty)

        preferences.restoreDefaultExcludedApps()
        XCTAssertEqual(preferences.excludedAppBundleIdentifiers, PasteboardCapturePolicy.defaultExcludedBundleIdentifiers)
    }
}
