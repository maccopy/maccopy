import MaccopyCore
import SwiftUI

struct ActionBar: View {
    let selectedEntry: ClipboardEntry?
    let itemCount: Int
    let onPaste: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void
    let onOpenSettings: () -> Void
    let onClearHistory: () -> Void

    @Environment(\.popoverTypography) private var typography

    var body: some View {
        HStack(spacing: 6) {
            if let entry = selectedEntry {
                ActionButton(title: "Paste", key: "↩", action: onPaste)
                ActionButton(title: entry.isPinned ? "Unpin" : "Pin", key: "⌘P", action: onTogglePin)
                    .keyboardShortcut("p", modifiers: .command)
                ActionButton(title: "Delete", key: "⌫", action: onDelete)
            } else {
                Text("\(itemCount) item\(itemCount == 1 ? "" : "s")")
                    .font(typography.secondary)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Menu {
                Button("Settings…", action: onOpenSettings)
                    .keyboardShortcut(",", modifiers: .command)
                Divider()
                Button("Clear History…", action: onClearHistory)
            } label: {
                Image(systemName: "gearshape")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .foregroundStyle(.secondary)
            .accessibilityLabel("More")
            .help("Settings and history")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }
}

private struct ActionButton: View {
    let title: String
    let key: String
    let action: () -> Void

    @Environment(\.popoverTypography) private var typography

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(key)
                    .font(typography.shortcut)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.secondary.opacity(0.6)))
                    .accessibilityHidden(true)
                Text(title)
                    .font(typography.secondary)
            }
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 4)
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .accessibilityLabel(title)
    }
}
