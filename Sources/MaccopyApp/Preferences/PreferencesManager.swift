import AppKit
import Combine
import MaccopyCore

@MainActor
final class PreferencesManager: ObservableObject {

    private enum Key {
        static let hotkey = "hotkey"
        static let maxHistory = "maxHistory"
        static let launchAtLogin = "launchAtLogin"
        static let iCloudSyncEnabled = "iCloudSyncEnabled"
        static let hasCompletedSetup = "hasCompletedSetup"
        static let showTimestamps = "showTimestamps"
        static let showCharCount = "showCharCount"
        static let showTypeIcon = "showTypeIcon"
        static let statusBarIconStyle = "statusBarIconStyle"
        static let excludedAppBundleIdentifiers = "excludedAppBundleIdentifiers"
        static let linkPreviewsEnabled = "linkPreviewsEnabled"
    }

    static let defaultMaxHistory = 50

    private let defaults: UserDefaults

    @Published var hotkey: KeyCombo {
        didSet { defaults.set(try? JSONEncoder().encode(hotkey), forKey: Key.hotkey) }
    }
    @Published var maxHistory: Int { didSet { defaults.set(maxHistory, forKey: Key.maxHistory) } }
    @Published var launchAtLogin: Bool {
        didSet {
            LaunchAtLogin.apply(enabled: launchAtLogin)
            defaults.set(launchAtLogin, forKey: Key.launchAtLogin)
        }
    }
    @Published var iCloudSyncEnabled: Bool { didSet { defaults.set(iCloudSyncEnabled, forKey: Key.iCloudSyncEnabled) } }
    @Published var hasCompletedSetup: Bool { didSet { defaults.set(hasCompletedSetup, forKey: Key.hasCompletedSetup) } }

    @Published var theme: ThemePreference {
        didSet {
            defaults.set(theme.rawValue, forKey: PreferenceKeys.appearanceMode)
            applyTheme()
        }
    }
    @Published var rowDensity: RowDensityPreference {
        didSet { defaults.set(rowDensity.rawValue, forKey: PreferenceKeys.rowDensity) }
    }
    @Published var textSize: Double {
        didSet { defaults.set(textSize, forKey: PreferenceKeys.itemFontSize) }
    }
    @Published var useGlassEffect: Bool { didSet { defaults.set(useGlassEffect, forKey: PreferenceKeys.useGlassEffect) } }
    @Published var showTimestamps: Bool { didSet { defaults.set(showTimestamps, forKey: Key.showTimestamps) } }
    @Published var showCharCount: Bool { didSet { defaults.set(showCharCount, forKey: Key.showCharCount) } }
    @Published var showTypeIcon: Bool { didSet { defaults.set(showTypeIcon, forKey: Key.showTypeIcon) } }
    @Published var statusBarIconStyle: StatusBarIconStyle {
        didSet { defaults.set(statusBarIconStyle.rawValue, forKey: Key.statusBarIconStyle) }
    }
    @Published var linkPreviewsEnabled: Bool {
        didSet { defaults.set(linkPreviewsEnabled, forKey: Key.linkPreviewsEnabled) }
    }
    @Published var excludedAppBundleIdentifiers: [String] {
        didSet {
            let normalized = PasteboardCapturePolicy.normalizedBundleIdentifierList(excludedAppBundleIdentifiers)
            guard normalized == excludedAppBundleIdentifiers else {
                excludedAppBundleIdentifiers = normalized
                return
            }
            defaults.set(excludedAppBundleIdentifiers, forKey: Key.excludedAppBundleIdentifiers)
        }
    }

    var textScale: TextScale { TextScale(pointSize: textSize) }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        PreferencesMigration.migrate(defaults)

        hotkey = defaults.data(forKey: Key.hotkey).flatMap { try? JSONDecoder().decode(KeyCombo.self, from: $0) } ?? .default
        let storedMaxHistory = defaults.integer(forKey: Key.maxHistory)
        maxHistory = storedMaxHistory > 0 ? storedMaxHistory : Self.defaultMaxHistory
        launchAtLogin = defaults.bool(forKey: Key.launchAtLogin)
        iCloudSyncEnabled = defaults.bool(forKey: Key.iCloudSyncEnabled)
        hasCompletedSetup = defaults.bool(forKey: Key.hasCompletedSetup)

        theme = ThemePreference(storedValue: defaults.string(forKey: PreferenceKeys.appearanceMode))
        rowDensity = RowDensityPreference(storedValue: defaults.string(forKey: PreferenceKeys.rowDensity))
        let storedTextSize = defaults.double(forKey: PreferenceKeys.itemFontSize)
        textSize = storedTextSize > 0 ? TextScale(pointSize: storedTextSize).pointSize : TextScale.basePointSize
        useGlassEffect = defaults.object(forKey: PreferenceKeys.useGlassEffect) as? Bool ?? true
        showTimestamps = defaults.object(forKey: Key.showTimestamps) as? Bool ?? true
        showCharCount = defaults.object(forKey: Key.showCharCount) as? Bool ?? true
        showTypeIcon = defaults.object(forKey: Key.showTypeIcon) as? Bool ?? true
        statusBarIconStyle = defaults.string(forKey: Key.statusBarIconStyle).flatMap(StatusBarIconStyle.init(rawValue:)) ?? .maccopy
        linkPreviewsEnabled = defaults.object(forKey: Key.linkPreviewsEnabled) as? Bool ?? false
        excludedAppBundleIdentifiers =
            defaults.stringArray(forKey: Key.excludedAppBundleIdentifiers)
            .map(PasteboardCapturePolicy.normalizedBundleIdentifierList) ?? PasteboardCapturePolicy.defaultExcludedBundleIdentifiers
    }

    func applyTheme() {
        guard NSApp != nil else { return }
        NSApp.appearance = theme.nsAppearance
        for window in NSApp.windows {
            window.appearance = theme.nsAppearance
        }
    }
}
