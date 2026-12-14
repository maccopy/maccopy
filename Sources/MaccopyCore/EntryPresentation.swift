import Foundation

public struct EntryPresentation: Equatable, Sendable {
    public enum Kind: String, Sendable {
        case text = "Text"
        case link = "Link"
        case image = "Image"
        case file = "File"
    }

    public let kind: Kind
    public let title: String
    public let detail: String?

    public init(entry: ClipboardEntry, fileSizeDescription: String? = nil) {
        switch entry.type {
        case .text where entry.isURL:
            kind = .link
            title = entry.linkPreview?.title ?? entry.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            detail = entry.linkPreview?.domain
        case .text:
            kind = .text
            title = Self.singleLine(entry.text ?? "")
            let count = entry.text?.count ?? 0
            detail = "\(count) character\(count == 1 ? "" : "s")"
        case .image:
            kind = .image
            title = "Image"
            detail = nil
        case .file:
            kind = .file
            title = entry.fileName ?? "File"
            detail = fileSizeDescription ?? entry.fileExtension?.uppercased()
        }
    }

    public func accessibilityLabel(age: String, isPinned: Bool, quickPasteNumber: Int?) -> String {
        var parts = [kind.rawValue, title.isEmpty ? "Empty" : title]
        if let detail, kind != .text { parts.append(detail) }
        parts.append("copied \(age)")
        if isPinned { parts.append("pinned") }
        if let quickPasteNumber { parts.append("Command \(quickPasteNumber) to paste") }
        return parts.joined(separator: ", ")
    }

    static func singleLine(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .replacingOccurrences(of: "\t", with: " ")
    }
}
