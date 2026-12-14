import Foundation

public enum SecureFileStore {
    public static let privateFileMode: Int16 = 0o600
    public static let privateDirectoryMode: Int16 = 0o700

    public static func ensurePrivateDirectory(_ directory: URL) throws {
        let fileManager = FileManager.default
        try rejectSymbolicLink(at: directory)
        try fileManager.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: privateDirectoryMode]
        )
        try rejectSymbolicLink(at: directory)
        try fileManager.setAttributes([.posixPermissions: privateDirectoryMode], ofItemAtPath: directory.path)
    }

    public static func isSymbolicLink(_ url: URL) -> Bool {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        return attributes?[.type] as? FileAttributeType == .typeSymbolicLink
    }

    private static func rejectSymbolicLink(at url: URL) throws {
        if isSymbolicLink(url) {
            throw PrivateDirectoryError.symbolicLinkOrNotDirectory(url.path)
        }
    }

    public static func writeAtomically(_ data: Data, to url: URL) throws {
        try ensurePrivateDirectory(url.deletingLastPathComponent())
        try rejectSymbolicLink(at: url)
        try data.write(to: url, options: [.atomic])
        try FileManager.default.setAttributes([.posixPermissions: privateFileMode], ofItemAtPath: url.path)
    }

    public static func restrictExistingTree(at root: URL) throws {
        let fileManager = FileManager.default
        try rejectSymbolicLink(at: root)
        guard fileManager.fileExists(atPath: root.path) else { return }
        try restrict(root)
        guard
            let enumerator = fileManager.enumerator(
                at: root,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: []
            )
        else { return }
        for case let item as URL in enumerator {
            try restrict(item)
        }
    }

    public static func permissions(of url: URL) -> Int16? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
            let mode = attributes[.posixPermissions] as? NSNumber
        else { return nil }
        return mode.int16Value & 0o777
    }

    private static func restrict(_ url: URL) throws {
        let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isSymbolicLink != true else { return }
        let mode = values.isDirectory == true ? privateDirectoryMode : privateFileMode
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url.path)
    }
}
