import Foundation

public enum HistoryLoadResult {
    case missing
    case loaded([ClipboardEntry])
    case corrupt(backup: URL, decodeError: Error)
    case corruptBackupFailed(decodeError: Error, backupError: Error)
    case unreadable(Error)

    public var entries: [ClipboardEntry] {
        if case .loaded(let entries) = self { return entries }
        return []
    }

    public var allowsOverwrite: Bool {
        switch self {
        case .missing, .loaded, .corrupt: return true
        case .corruptBackupFailed, .unreadable: return false
        }
    }
}

public enum HistoryFile {
    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter
    }()

    public static func load(from url: URL, now: Date = Date()) -> HistoryLoadResult {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            return .unreadable(error)
        }
        do {
            return .loaded(try JSONDecoder().decode([ClipboardEntry].self, from: data))
        } catch let decodeError {
            do {
                return .corrupt(backup: try backupCorruptFile(at: url, now: now), decodeError: decodeError)
            } catch let backupError {
                return .corruptBackupFailed(decodeError: decodeError, backupError: backupError)
            }
        }
    }

    public static func corruptBackupURL(for url: URL, now: Date, isTaken: (URL) -> Bool) -> URL {
        let directory = url.deletingLastPathComponent()
        let baseName = url.deletingPathExtension().lastPathComponent
        let fileExtension = url.pathExtension
        let stamp = timestampFormatter.string(from: now)
        var attempt = 1
        while true {
            let suffix = attempt == 1 ? "" : "-\(attempt)"
            var name = "\(baseName).corrupt-\(stamp)\(suffix)"
            if !fileExtension.isEmpty { name += ".\(fileExtension)" }
            let candidate = directory.appendingPathComponent(name)
            if !isTaken(candidate) { return candidate }
            attempt += 1
        }
    }

    public static func backupCorruptFile(at url: URL, now: Date) throws -> URL {
        let backup = corruptBackupURL(for: url, now: now) {
            FileManager.default.fileExists(atPath: $0.path)
        }
        try FileManager.default.copyItem(at: url, to: backup)
        try FileManager.default.setAttributes(
            [.posixPermissions: SecureFileStore.privateFileMode], ofItemAtPath: backup.path)
        return backup
    }
}
