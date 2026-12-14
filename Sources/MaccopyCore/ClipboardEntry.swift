import Foundation

public enum ClipboardContentType: String, Codable {
    case text
    case image
    case file
}

public struct ClipboardEntry: Identifiable, Equatable {
    public let id: UUID
    public let type: ClipboardContentType
    public var text: String?
    public var imageFileName: String?
    public var fileURLString: String?
    public var fileName: String?
    public let date: Date
    public var isPinned: Bool
    public var linkPreview: LinkPreview?
    public var originalImageFileName: String?
    public var originalImageType: String?
    public var imageContentHash: String?

    public init(
        id: UUID, type: ClipboardContentType, text: String?, imageFileName: String?,
        fileURLString: String?, fileName: String?, date: Date, isPinned: Bool,
        linkPreview: LinkPreview?, originalImageFileName: String? = nil,
        originalImageType: String? = nil, imageContentHash: String? = nil
    ) {
        self.id = id
        self.type = type
        self.text = text
        self.imageFileName = imageFileName
        self.fileURLString = fileURLString
        self.fileName = fileName
        self.date = date
        self.isPinned = isPinned
        self.linkPreview = linkPreview
        self.originalImageFileName = originalImageFileName
        self.originalImageType = originalImageType
        self.imageContentHash = imageContentHash
    }

    public static func makeText(_ content: String, date: Date = Date()) -> ClipboardEntry {
        ClipboardEntry(
            id: UUID(), type: .text, text: content, imageFileName: nil,
            fileURLString: nil, fileName: nil, date: date, isPinned: false,
            linkPreview: nil)
    }

    public static func makeImage(fileName: String, date: Date = Date()) -> ClipboardEntry {
        ClipboardEntry(
            id: UUID(), type: .image, text: nil, imageFileName: fileName,
            fileURLString: nil, fileName: nil, date: date, isPinned: false,
            linkPreview: nil)
    }

    public static func makeImage(
        thumbnailFileName: String?, originalFileName: String?, originalType: String?,
        contentHash: String, date: Date = Date()
    ) -> ClipboardEntry {
        ClipboardEntry(
            id: UUID(), type: .image, text: nil, imageFileName: thumbnailFileName,
            fileURLString: nil, fileName: nil, date: date, isPinned: false,
            linkPreview: nil, originalImageFileName: originalFileName,
            originalImageType: originalType, imageContentHash: contentHash)
    }

    public var imageFileNames: [String] {
        [imageFileName, originalImageFileName].compactMap { $0 }
    }

    public static func makeFile(url: URL, date: Date = Date()) -> ClipboardEntry {
        ClipboardEntry(
            id: UUID(), type: .file, text: nil, imageFileName: nil,
            fileURLString: url.absoluteString, fileName: url.lastPathComponent,
            date: date, isPinned: false, linkPreview: nil)
    }

    public var fileURL: URL? {
        fileURLString.flatMap { URL(string: $0) }
    }

    public var isURL: Bool {
        guard type == .text, let t = text?.trimmingCharacters(in: .whitespacesAndNewlines)
        else { return false }
        return (t.hasPrefix("http://") || t.hasPrefix("https://"))
            && !t.contains(" ") && !t.contains("\n")
    }

    public var fileExtension: String? {
        guard type == .file else { return nil }
        let ext = fileURL?.pathExtension ?? (fileName as NSString?)?.pathExtension ?? ""
        return ext.isEmpty ? nil : ext.uppercased()
    }

    public var searchableText: String {
        switch type {
        case .text:
            let base = text ?? ""
            if let preview = linkPreview {
                return [base, preview.title, preview.domain]
                    .compactMap { $0 }.joined(separator: " ")
            }
            return base
        case .image: return "image photo picture"
        case .file: return fileName ?? "file document"
        }
    }
}

extension ClipboardEntry: Codable {
    enum CodingKeys: String, CodingKey {
        case id, type, text, imageFileName, fileURLString, fileName, date, isPinned, linkPreview
        case originalImageFileName, originalImageType, imageContentHash
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        type = (try c.decodeIfPresent(ClipboardContentType.self, forKey: .type)) ?? .text
        text = try c.decodeIfPresent(String.self, forKey: .text)
        imageFileName = try c.decodeIfPresent(String.self, forKey: .imageFileName)
        fileURLString = try c.decodeIfPresent(String.self, forKey: .fileURLString)
        fileName = try c.decodeIfPresent(String.self, forKey: .fileName)
        date = try c.decode(Date.self, forKey: .date)
        isPinned = (try c.decodeIfPresent(Bool.self, forKey: .isPinned)) ?? false
        linkPreview = try c.decodeIfPresent(LinkPreview.self, forKey: .linkPreview)
        originalImageFileName = try c.decodeIfPresent(String.self, forKey: .originalImageFileName)
        originalImageType = try c.decodeIfPresent(String.self, forKey: .originalImageType)
        imageContentHash = try c.decodeIfPresent(String.self, forKey: .imageContentHash)
    }
}
