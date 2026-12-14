import MaccopyCore
import SwiftUI

struct HistoryListView: View {
    let pinned: [ClipboardEntry]
    let recent: [ClipboardEntry]
    let selectedID: UUID?
    let onSelect: (ClipboardEntry) -> Void
    let onPaste: (ClipboardEntry) -> Void
    let onTogglePin: (ClipboardEntry) -> Void
    let onDelete: (ClipboardEntry) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 1) {
                    if !pinned.isEmpty {
                        HistorySectionHeader(title: "Pinned")
                        rows(pinned, offset: 0)
                    }
                    if !recent.isEmpty {
                        if !pinned.isEmpty {
                            HistorySectionHeader(title: "Recent")
                        }
                        rows(recent, offset: pinned.count)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.bottom, 6)
            }
            .onChange(of: selectedID) { _, id in
                guard let id else { return }
                proxy.scrollTo(id)
            }
        }
    }

    private func rows(_ entries: [ClipboardEntry], offset: Int) -> some View {
        ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
            ClipboardRowView(
                entry: entry,
                isSelected: entry.id == selectedID,
                quickPasteNumber: HistorySelection.quickPasteNumber(forIndex: offset + index),
                onSelect: { onSelect(entry) },
                onPaste: { onPaste(entry) },
                onTogglePin: { onTogglePin(entry) },
                onDelete: { onDelete(entry) }
            )
            .id(entry.id)
        }
    }
}

private struct HistorySectionHeader: View {
    let title: String

    @Environment(\.popoverTypography) private var typography

    var body: some View {
        Text(title)
            .font(typography.sectionHeader)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.top, 8)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
    }
}
