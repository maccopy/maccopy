import Foundation

public struct LinkPreview: Codable, Equatable {
    public var title: String?
    public var domain: String
    public var faviconURL: String?

    public init(title: String?, domain: String, faviconURL: String?) {
        self.title = title
        self.domain = domain
        self.faviconURL = faviconURL
    }
}
