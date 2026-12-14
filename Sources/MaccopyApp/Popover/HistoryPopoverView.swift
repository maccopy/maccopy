import MaccopyCore
import SwiftUI

struct HistoryPopoverView: View {
    let actions: PopoverActions

    @EnvironmentObject private var store: ClipboardStore
    @EnvironmentObject private var preferences: PreferencesManager
    @State private var selectedID: UUID?
    @State private var isConfirmingClear = false
    @FocusState private var focus: PopoverFocus?

    private var visibleEntries: [ClipboardEntry] {
        let filtered = store.filtered
        return filtered.filter(\.isPinned) + filtered.filter { !$0.isPinned }
    }

    private var visibleIDs: [UUID] { visibleEntries.map(\.id) }

    private var selectedEntry: ClipboardEntry? {
        let entries = visibleEntries
        guard let id = HistorySelection.resolved(selectedID, in: entries.map(\.id)) else { return nil }
        return entries.first { $0.id == id }
    }

    var body: some View {
        VStack(spacing: 0) {
            HistorySearchField(
                query: $store.searchQuery,
                focus: $focus,
                field: .search,
                onSubmit: pasteSelected,
                onMoveDown: { moveSelection(by: 1) },
                onEscape: handleEscape
            )
            if let warning = store.imageSaveWarning {
                ImageSaveWarningBanner(message: warning, onDismiss: store.dismissImageSaveWarning)
            }
            Divider()
            content
            Divider()
            ActionBar(
                selectedEntry: selectedEntry,
                itemCount: store.entries.count,
                onPaste: pasteSelected,
                onTogglePin: { selectedEntry.map(store.togglePin) },
                onDelete: deleteSelected,
                onOpenSettings: actions.openSettings,
                onClearHistory: { isConfirmingClear = true }
            )
        }
        .frame(width: PopoverMetrics.width, height: PopoverMetrics.height)
        .background(background)
        .background(QuickPasteShortcuts(itemCount: visibleEntries.count, onPaste: pasteItem(at:)))
        .clipShape(RoundedRectangle(cornerRadius: PopoverMetrics.cornerRadius))
        .environment(\.popoverTypography, PopoverTypography(scale: preferences.textScale))
        .preferredColorScheme(preferences.theme.colorScheme)
        .onKeyPress(.upArrow) {
            moveSelection(by: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveSelection(by: 1)
            return .handled
        }
        .onKeyPress(.return) {
            pasteSelected()
            return .handled
        }
        .onKeyPress(.escape) {
            handleEscape()
            return .handled
        }
        .onKeyPress(.delete) {
            guard focus == .list else { return .ignored }
            deleteSelected()
            return .handled
        }
        .onChange(of: store.searchQuery) { _, _ in selectedID = visibleIDs.first }
        .onAppear {
            selectedID = visibleIDs.first
            focus = .search
        }
        .confirmationDialog("Clear history?", isPresented: $isConfirmingClear) {
            Button("Clear History", role: .destructive, action: store.clear)
        } message: {
            let count = store.entries.filter { !$0.isPinned }.count
            Text("This removes \(count) item\(count == 1 ? "" : "s"). Pinned items are kept.")
        }
    }

    @ViewBuilder
    private var content: some View {
        let entries = visibleEntries
        if entries.isEmpty {
            EmptyHistoryView(
                query: store.searchQuery,
                hotkey: preferences.hotkey.displayString,
                onClearSearch: { store.searchQuery = "" }
            )
        } else {
            HistoryListView(
                pinned: entries.filter(\.isPinned),
                recent: entries.filter { !$0.isPinned },
                selectedID: selectedEntry?.id,
                onSelect: { entry in
                    selectedID = entry.id
                    focus = .list
                },
                onPaste: store.paste,
                onTogglePin: store.togglePin,
                onDelete: delete
            )
            .focusable()
            .focusEffectDisabled()
            .focused($focus, equals: .list)
            if let entry = selectedEntry, PreviewPane.shouldShow(entry) {
                Divider()
                PreviewPane(entry: entry)
            }
        }
    }

    @ViewBuilder
    private var background: some View {
        if preferences.useGlassEffect {
            Rectangle().fill(.regularMaterial)
        } else {
            Color(nsColor: .windowBackgroundColor)
        }
    }

    private func moveSelection(by delta: Int) {
        selectedID = HistorySelection.moved(from: selectedEntry?.id, by: delta, in: visibleIDs)
        if focus == .search, delta > 0 { focus = .list }
    }

    private func pasteSelected() {
        guard let entry = selectedEntry else { return }
        store.paste(entry)
    }

    private func pasteItem(at index: Int) {
        let entries = visibleEntries
        guard let resolved = HistorySelection.index(forQuickPasteNumber: index + 1, count: entries.count) else { return }
        store.paste(entries[resolved])
    }

    private func deleteSelected() {
        guard let entry = selectedEntry else { return }
        delete(entry)
    }

    private func delete(_ entry: ClipboardEntry) {
        let next = HistorySelection.afterRemoving(entry.id, from: visibleIDs)
        store.delete(entry)
        selectedID = next
    }

    private func handleEscape() {
        if !store.searchQuery.isEmpty {
            store.searchQuery = ""
            focus = .search
        } else {
            actions.close()
        }
    }
}

enum PopoverFocus: Hashable {
    case search
    case list
}
