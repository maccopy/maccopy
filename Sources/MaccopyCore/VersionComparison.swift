import Foundation

public enum VersionComparison {
    public static func normalized(_ tag: String) -> String {
        tag.trimmingCharacters(in: .init(charactersIn: "v"))
    }

    public static func isNewer(_ tag: String, than currentVersion: String) -> Bool {
        normalized(tag).compare(currentVersion, options: .numeric) == .orderedDescending
    }
}
