import MaccopyCore
import SwiftUI

struct ClipboardRowView: View {
    let entry: ClipboardEntry
    let isSelected: Bool
    let quickPasteNumber: Int?
    let onSelect: () -> Void
    let onPaste: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    @EnvironmentObject private var store: ClipboardStore
    @EnvironmentObject private var preferences: PreferencesManager
    @Environment(\.popoverTypography) private var typography
    @State private var isHovered = false

    private var presentation: EntryPresentation {
        EntryPresentation(entry: entry, fileSizeDescription: fileSizeDescription)
    }

    private var primaryColor: Color { isSelected ? .white : .primary }
    private var secondaryColor: Color { isSelected ? .white.opacity(0.88) : .secondary }

    var body: some View {
        HStack(spacing: 10) {
            if preferences.showTypeIcon {
                RowGlyph(entry: entry, isSelected: isSelected)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(presentation.title)
                    .font(typography.primary)
                    .foregroundStyle(primaryColor)
                    .lineLimit(presentation.kind == .text && preferences.rowDensity == .comfortable ? 2 : 1)
                if let detail = detailLine {
                    Text(detail)
                        .font(typography.secondary)
                        .foregroundStyle(secondaryColor)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if entry.isPinned {
                Image(systemName: "pin.fill")
                    .font(typography.secondary)
                    .foregroundStyle(secondaryColor)
                    .accessibilityHidden(true)
            }
            if let quickPasteNumber {
                Text("⌘\(quickPasteNumber)")
                    .font(typography.shortcut)
                    .foregroundStyle(secondaryColor)
                    .fixedSize()
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, preferences.rowDensity == .compact ? 3 : 6)
        .frame(
            minHeight: PopoverMetrics.minimumRowHeight(density: preferences.rowDensity, scale: preferences.textScale)
        )
        .background(RoundedRectangle(cornerRadius: 7).fill(background))
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .onTapGesture(count: 2, perform: onPaste)
        .onTapGesture(perform: onSelect)
        .contextMenu { ClipboardRowMenu(entry: entry, onPaste: onPaste, onTogglePin: onTogglePin, onDelete: onDelete) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            presentation.accessibilityLabel(age: age, isPinned: entry.isPinned, quickPasteNumber: quickPasteNumber)
        )
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onPaste)
        .accessibilityAction(named: "Paste", onPaste)
        .accessibilityAction(named: entry.isPinned ? "Unpin" : "Pin", onTogglePin)
        .accessibilityAction(named: "Delete", onDelete)
        .task(id: entry.id) { store.fetchLinkPreviewIfNeeded(for: entry) }
    }

    private var background: Color {
        if isSelected { return .accentColor }
        return isHovered ? Color.primary.opacity(0.06) : .clear
    }

    private var age: String {
        let now = Date()
        if now.timeIntervalSince(entry.date) < 60 { return "just now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: entry.date, relativeTo: now)
    }

    private var detailLine: String? {
        var parts: [String] = []
        if let detail = presentation.detail, presentation.kind != .text || preferences.showCharCount {
            parts.append(detail)
        }
        if preferences.showTimestamps { parts.append(age) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var fileSizeDescription: String? {
        guard entry.type == .file, let url = entry.fileURL,
            let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        else { return nil }
        return ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
    }
}

struct ClipboardRowMenu: View {
    let entry: ClipboardEntry
    let onPaste: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button("Paste", systemImage: "arrow.up.to.line", action: onPaste)
        if entry.type == .text, let text = entry.text {
            Button("Copy to Clipboard", systemImage: "doc.on.doc") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            }
        }
        Divider()
        Button(entry.isPinned ? "Unpin" : "Pin", systemImage: entry.isPinned ? "pin.slash" : "pin", action: onTogglePin)
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
    }
}
