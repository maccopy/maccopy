import CryptoKit
import Foundation

public enum ImageFormat {
    public static let png = "public.png"
    public static let jpeg = "public.jpeg"
    public static let heic = "public.heic"
    public static let gif = "com.compuserve.gif"
    public static let tiff = "public.tiff"

    public static let preferredTypes = [png, jpeg, heic, gif, tiff]

    private static let extensions: [String: String] = [
        png: "png", jpeg: "jpg", heic: "heic", gif: "gif", tiff: "tiff",
    ]

    public static func fileExtension(forType type: String) -> String? {
        extensions[type]
    }

    public static func preferredType(among available: [String]) -> String? {
        preferredTypes.first(where: available.contains)
    }
}

public enum ImageSaveOutcome: Equatable {
    case complete
    case thumbnailOnly
    case originalOnly
    case failed

    public static func from(originalSaved: Bool, thumbnailSaved: Bool) -> ImageSaveOutcome {
        switch (originalSaved, thumbnailSaved) {
        case (true, true): return .complete
        case (false, true): return .thumbnailOnly
        case (true, false): return .originalOnly
        case (false, false): return .failed
        }
    }

    public var keepsEntry: Bool { self != .failed }
}

public enum ImageStorage {
    public static let maxOriginalBytes = 50 * 1024 * 1024
    public static let thumbnailMaxDimension: Double = 500

    private static let hexCharacters = Set("0123456789abcdef")

    public static func contentHash(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    public static func isValidContentHash(_ hash: String) -> Bool {
        hash.count == 64 && hash.allSatisfy(hexCharacters.contains)
    }

    public static func thumbnailFileName(forHash hash: String) -> String? {
        guard isValidContentHash(hash) else { return nil }
        return "\(hash)-thumb.png"
    }

    public static func originalFileName(forHash hash: String, type: String) -> String? {
        guard isValidContentHash(hash), let fileExtension = ImageFormat.fileExtension(forType: type)
        else { return nil }
        return "\(hash).\(fileExtension)"
    }

    public static func shouldStoreOriginal(byteCount: Int) -> Bool {
        byteCount > 0 && byteCount <= maxOriginalBytes
    }

    public static func referencedFileNames(in entries: [ClipboardEntry]) -> Set<String> {
        Set(entries.lazy.filter { $0.type == .image }.flatMap(\.imageFileNames))
    }

    public static func orphanedFileNames(existing: [String], entries: [ClipboardEntry]) -> [String] {
        let referenced = referencedFileNames(in: entries)
        return existing
            .filter { !$0.hasPrefix(".") && !referenced.contains($0) }
            .sorted()
    }

    public static func unreferencedFileNames(
        of removed: [ClipboardEntry], remaining: [ClipboardEntry]
    ) -> [String] {
        let stillReferenced = referencedFileNames(in: remaining)
        return Array(Set(removed.flatMap(\.imageFileNames)).subtracting(stillReferenced))
            .filter(isSafeFileName)
            .sorted()
    }

    @discardableResult
    public static func removeOrphanedFiles(in directory: URL, keeping entries: [ClipboardEntry]) throws -> [String] {
        let existing = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        let orphans = orphanedFileNames(existing: existing, entries: entries).filter(isSafeFileName)
        for name in orphans {
            try FileManager.default.removeItem(at: directory.appendingPathComponent(name))
        }
        return orphans
    }

    public static func isSafeFileName(_ name: String) -> Bool {
        !name.isEmpty && !name.hasPrefix(".") && !name.contains("/") && name != ".."
    }
}
