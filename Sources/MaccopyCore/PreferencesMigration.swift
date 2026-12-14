import Foundation

public enum ThemePreference: String, CaseIterable, Sendable {
    case system, light, dark

    public init(storedValue: String?) {
        self = storedValue.flatMap(ThemePreference.init(rawValue:)) ?? .system
    }
}

public enum RowDensityPreference: String, CaseIterable, Sendable {
    case compact, comfortable

    public init(storedValue: String?) {
        switch storedValue {
        case RowDensityPreference.compact.rawValue: self = .compact
        default: self = .comfortable
        }
    }
}

public enum PreferenceKeys {
    public static let schemaVersion = "preferencesSchemaVersion"
    public static let appearanceMode = "appearanceMode"
    public static let rowDensity = "rowDensity"
    public static let itemFontSize = "itemFontSize"
    public static let useGlassEffect = "useGlassEffect"

    public static let removedInVersion2 = [
        "popoverWidth",
        "popoverHeight",
        "popoverCornerRadius",
        "overlayOpacity",
        "searchBarStyle",
        "showSelectionStripe",
        "itemFontDesign",
        "accentColorTheme",
    ]
}

public enum PreferencesMigration {
    public static let currentVersion = 2
    public static let legacyDefaultItemFontSize = 12.0

    public static func migrate(_ defaults: UserDefaults) {
        let storedVersion = defaults.integer(forKey: PreferenceKeys.schemaVersion)
        guard storedVersion < currentVersion else { return }

        for key in PreferenceKeys.removedInVersion2 {
            defaults.removeObject(forKey: key)
        }

        if let density = defaults.string(forKey: PreferenceKeys.rowDensity) {
            defaults.set(RowDensityPreference(storedValue: density).rawValue, forKey: PreferenceKeys.rowDensity)
        }

        if let theme = defaults.string(forKey: PreferenceKeys.appearanceMode),
            ThemePreference(rawValue: theme) == nil
        {
            defaults.removeObject(forKey: PreferenceKeys.appearanceMode)
        }

        if defaults.object(forKey: PreferenceKeys.itemFontSize) != nil {
            let size = defaults.double(forKey: PreferenceKeys.itemFontSize)
            if size == legacyDefaultItemFontSize || !TextScale.supportedPointSizes.contains(size) {
                defaults.removeObject(forKey: PreferenceKeys.itemFontSize)
            }
        }

        defaults.set(currentVersion, forKey: PreferenceKeys.schemaVersion)
    }
}
