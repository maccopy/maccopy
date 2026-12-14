import MaccopyCore

extension PreferencesManager {
    var capturePolicy: PasteboardCapturePolicy {
        PasteboardCapturePolicy(excludedBundleIdentifiers: excludedAppBundleIdentifiers)
    }

    @discardableResult
    func addExcludedApp(_ rawBundleIdentifier: String) -> Bool {
        guard let bundleIdentifier = PasteboardCapturePolicy.normalizedBundleIdentifier(rawBundleIdentifier),
            !excludedAppBundleIdentifiers.contains(where: { $0.caseInsensitiveCompare(bundleIdentifier) == .orderedSame })
        else { return false }
        excludedAppBundleIdentifiers.append(bundleIdentifier)
        return true
    }

    func removeExcludedApp(_ bundleIdentifier: String) {
        excludedAppBundleIdentifiers.removeAll { $0 == bundleIdentifier }
    }

    func restoreDefaultExcludedApps() {
        excludedAppBundleIdentifiers = PasteboardCapturePolicy.defaultExcludedBundleIdentifiers
    }
}
