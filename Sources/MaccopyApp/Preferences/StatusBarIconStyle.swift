enum StatusBarIconStyle: String, Codable, CaseIterable {
    case maccopy, clipboard, doc, paste, scissors, terminal

    var displayName: String {
        switch self {
        case .maccopy: return "Maccopy"
        case .clipboard: return "Clipboard"
        case .doc: return "Document"
        case .paste: return "Paste"
        case .scissors: return "Scissors"
        case .terminal: return "Terminal"
        }
    }

    var symbolName: String {
        switch self {
        case .maccopy: return "doc.on.clipboard.fill"
        case .clipboard: return "doc.on.clipboard.fill"
        case .doc: return "doc.fill"
        case .paste: return "clipboard.fill"
        case .scissors: return "scissors"
        case .terminal: return "terminal.fill"
        }
    }
}
