import SwiftUI

struct EmptyHistoryView: View {
    let query: String
    let hotkey: String
    let onClearSearch: () -> Void

    @Environment(\.popoverTypography) private var typography

    private var isSearching: Bool { !query.isEmpty }

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: isSearching ? "magnifyingglass" : "doc.on.clipboard")
                .font(typography.emptySymbol)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(isSearching ? "Nothing matches “\(query)”" : "Your history starts with the next copy")
                .font(typography.emptyTitle)
                .multilineTextAlignment(.center)
            Text(
                isSearching
                    ? "Search looks at text, link titles and file names."
                    : "Copy text, an image or a file in any app and it shows up here. Open this list anytime with \(hotkey)."
            )
            .font(typography.emptyBody)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            if isSearching {
                Button("Clear Search", action: onClearSearch)
                    .padding(.top, 4)
            } else {
                Label("Passwords copied from password managers are never saved.", systemImage: "lock")
                    .font(typography.secondary)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
