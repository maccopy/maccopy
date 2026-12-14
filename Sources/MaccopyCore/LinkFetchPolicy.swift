import Foundation

public enum LinkFetchRejection: Equatable, Sendable {
    case invalidURL
    case insecureScheme
    case credentials
    case queryString
    case sensitiveFragment
    case nonDefaultPort
    case ipLiteral
    case privateHost
    case invalidHost
}

public enum LinkFetchPolicy {
    public static let maxPageBytes = 256 * 1024
    public static let maxFaviconBytes = 64 * 1024
    public static let requestTimeout: TimeInterval = 4
    public static let maxRedirects = 3

    private static let privateHostNames: Set<String> = ["localhost"]
    private static let privateHostSuffixes = [
        ".localhost", ".local", ".internal", ".home.arpa", ".lan", ".intranet",
    ]
    private static let sensitiveFragmentMarkers = [
        "=", "token", "key", "secret", "auth", "code", "session", "password", "sig",
    ]
    private static let hostLabelCharacters = CharacterSet(
        charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-"
    )
    private static let numericLookingCharacters = CharacterSet(
        charactersIn: "0123456789abcdefx."
    )

    public static func evaluate(urlString: String) -> LinkFetchRejection? {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.contains("\\"), let components = URLComponents(string: trimmed) else {
            return .invalidURL
        }
        return evaluate(components)
    }

    public static func evaluate(_ url: URL) -> LinkFetchRejection? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true) else {
            return .invalidURL
        }
        return evaluate(components)
    }

    public static func isAllowed(_ url: URL) -> Bool {
        evaluate(url) == nil
    }

    public static func evaluate(_ components: URLComponents) -> LinkFetchRejection? {
        guard components.scheme?.lowercased() == "https" else { return .insecureScheme }
        if components.percentEncodedUser != nil || components.percentEncodedPassword != nil {
            return .credentials
        }
        guard let rawHost = components.percentEncodedHost, !rawHost.isEmpty else { return .invalidURL }
        if components.percentEncodedQuery != nil { return .queryString }
        if let fragment = components.percentEncodedFragment, isSensitiveFragment(fragment) {
            return .sensitiveFragment
        }
        if let port = components.port, port != 443 { return .nonDefaultPort }
        return evaluateHost(rawHost)
    }

    public static func evaluateHost(_ rawHost: String) -> LinkFetchRejection? {
        var host = rawHost.lowercased()
        if host.hasPrefix("[") || host.contains(":") { return .ipLiteral }
        if host.hasSuffix(".") { host.removeLast() }
        guard !host.isEmpty, !host.contains("%"), !host.hasSuffix(".") else { return .invalidHost }

        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard let topLevel = labels.last else { return .invalidHost }
        if host.unicodeScalars.allSatisfy(numericLookingCharacters.contains),
            !isAlphabeticTopLevel(topLevel)
        {
            return .ipLiteral
        }
        if privateHostNames.contains(host) || privateHostSuffixes.contains(where: host.hasSuffix) {
            return .privateHost
        }
        guard labels.count >= 2 else { return .privateHost }
        for label in labels {
            guard !label.isEmpty, label.count <= 63,
                !label.hasPrefix("-"), !label.hasSuffix("-"),
                label.unicodeScalars.allSatisfy(hostLabelCharacters.contains)
            else { return .invalidHost }
        }
        guard isAlphabeticTopLevel(topLevel) else { return .invalidHost }
        return nil
    }

    public static func isSensitiveFragment(_ fragment: String) -> Bool {
        let lowered = (fragment.removingPercentEncoding ?? fragment).lowercased()
        return sensitiveFragmentMarkers.contains(where: lowered.contains)
    }

    public static func isPublicAddress(_ address: String) -> Bool {
        var ipv4 = in_addr()
        if inet_pton(AF_INET, address, &ipv4) == 1 {
            return isPublicIPv4(bytes: withUnsafeBytes(of: ipv4.s_addr) { Array($0) })
        }
        var ipv6 = in6_addr()
        let unscoped = address.split(separator: "%", maxSplits: 1).first.map(String.init) ?? address
        if inet_pton(AF_INET6, unscoped, &ipv6) == 1 {
            return isPublicIPv6(bytes: withUnsafeBytes(of: ipv6) { Array($0) })
        }
        return false
    }

    public static func areAllPublic(_ addresses: [String]) -> Bool {
        !addresses.isEmpty && addresses.allSatisfy(isPublicAddress)
    }

    private static func isAlphabeticTopLevel(_ label: Substring) -> Bool {
        if label.hasPrefix("xn--") { return label.count > 4 }
        return (2...63).contains(label.count) && label.allSatisfy { $0.isASCII && $0.isLetter }
    }

    private static func isPublicIPv4(bytes: [UInt8]) -> Bool {
        guard bytes.count == 4 else { return false }
        let (a, b, c) = (bytes[0], bytes[1], bytes[2])
        switch a {
        case 0, 10, 127: return false
        case 100 where (64...127).contains(b): return false
        case 169 where b == 254: return false
        case 172 where (16...31).contains(b): return false
        case 192 where b == 168: return false
        case 192 where b == 0 && (c == 0 || c == 2): return false
        case 198 where b == 18 || b == 19: return false
        case 198 where b == 51 && c == 100: return false
        case 203 where b == 0 && c == 113: return false
        case 224...255: return false
        default: return true
        }
    }

    private static func isPublicIPv6(bytes: [UInt8]) -> Bool {
        guard bytes.count == 16 else { return false }
        if bytes[0..<15].allSatisfy({ $0 == 0 }) { return false }
        if bytes[0..<10].allSatisfy({ $0 == 0 }) && bytes[10] == 0xff && bytes[11] == 0xff {
            return isPublicIPv4(bytes: Array(bytes[12..<16]))
        }
        if bytes[0..<12].allSatisfy({ $0 == 0 }) {
            return isPublicIPv4(bytes: Array(bytes[12..<16]))
        }
        if bytes[0] == 0x00 && bytes[1] == 0x64 && bytes[2] == 0xff && bytes[3] == 0x9b {
            return isPublicIPv4(bytes: Array(bytes[12..<16]))
        }
        if bytes[0] & 0xfe == 0xfc { return false }
        if bytes[0] == 0xfe && bytes[1] & 0xc0 == 0x80 { return false }
        if bytes[0] == 0xff { return false }
        if bytes[0] == 0x20 && bytes[1] == 0x01 && bytes[2] == 0x0d && bytes[3] == 0xb8 { return false }
        if bytes[0] == 0x20 && bytes[1] == 0x02 {
            return isPublicIPv4(bytes: Array(bytes[2..<6]))
        }
        return true
    }
}
