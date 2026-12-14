import Foundation

public enum UpdateDisabledReason: CaseIterable, Equatable, Sendable {
    case missingFeedURL
    case insecureFeedURL
    case missingPublicKey
    case placeholderPublicKey
    case invalidPublicKey

    public var message: String {
        switch self {
        case .missingFeedURL:
            return "Updates are disabled in this build: no update feed is configured."
        case .insecureFeedURL:
            return "Updates are disabled in this build: the update feed must use HTTPS."
        case .missingPublicKey, .placeholderPublicKey:
            return "Updates are disabled in this build: no update signing key is configured."
        case .invalidPublicKey:
            return "Updates are disabled in this build: the update signing key is invalid."
        }
    }
}

public enum UpdateAvailability: Equatable, Sendable {
    case enabled
    case disabled(UpdateDisabledReason)

    public var isEnabled: Bool { self == .enabled }
}

public enum UpdateConfiguration {
    public static let feedURLKey = "SUFeedURL"
    public static let publicKeyKey = "SUPublicEDKey"
    public static let publicKeyPlaceholder = "REPLACE_WITH_SPARKLE_PUBLIC_ED_KEY"

    private static let ed25519PublicKeyLength = 32

    public static func availability(infoDictionary: [String: Any]?) -> UpdateAvailability {
        guard let feed = trimmedString(infoDictionary?[feedURLKey]) else {
            return .disabled(.missingFeedURL)
        }
        guard isSecureFeed(feed) else {
            return .disabled(.insecureFeedURL)
        }
        guard let key = trimmedString(infoDictionary?[publicKeyKey]) else {
            return .disabled(.missingPublicKey)
        }
        guard key != publicKeyPlaceholder else {
            return .disabled(.placeholderPublicKey)
        }
        guard let keyData = Data(base64Encoded: key), keyData.count == ed25519PublicKeyLength else {
            return .disabled(.invalidPublicKey)
        }
        return .enabled
    }

    private static func trimmedString(_ value: Any?) -> String? {
        guard let string = value as? String else { return nil }
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func isSecureFeed(_ feed: String) -> Bool {
        guard let components = URLComponents(string: feed),
              components.scheme?.lowercased() == "https",
              let host = components.host, !host.isEmpty
        else { return false }
        return true
    }
}

public enum AppVersion {
    public static let developmentBuild = "dev"

    public static func display(infoDictionary: [String: Any]?) -> String {
        guard let version = infoDictionary?["CFBundleShortVersionString"] as? String, !version.isEmpty else {
            return developmentBuild
        }
        return version
    }
}
