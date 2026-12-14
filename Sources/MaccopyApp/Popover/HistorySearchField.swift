import SwiftUI

struct HistorySearchField<Field: Hashable>: View {
    @Binding var query: String
    let focus: FocusState<Field?>.Binding
    let field: Field
    let onSubmit: () -> Void
    let onMoveDown: () -> Void
    let onEscape: () -> Void

    @Environment(\.popoverTypography) private var typography

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search history", text: $query)
                .textFieldStyle(.plain)
                .font(typography.primary)
                .focused(focus, equals: field)
                .accessibilityLabel("Search history")
                .onKeyPress(.return) {
                    onSubmit()
                    return .handled
                }
                .onKeyPress(.downArrow) {
                    onMoveDown()
                    return .handled
                }
                .onKeyPress(.escape) {
                    onEscape()
                    return .handled
                }
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)))
        .padding(10)
    }
}
