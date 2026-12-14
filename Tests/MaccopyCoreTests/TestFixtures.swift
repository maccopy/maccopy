import Foundation
import MaccopyCore

func pinned(_ entry: ClipboardEntry) -> ClipboardEntry {
    var copy = entry
    copy.isPinned = true
    return copy
}
