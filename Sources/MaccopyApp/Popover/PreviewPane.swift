import AppKit
import MaccopyCore
import SwiftUI

struct PreviewPane: View {
    let entry: ClipboardEntry

    @EnvironmentObject private var store: ClipboardStore
    @Environment(\.popoverTypography) private var typography

    static func shouldShow(_ entry: ClipboardEntry) -> Bool {
        switch entry.type {
        case .text: return (entry.text?.count ?? 0) > PopoverMetrics.previewCharacterThreshold
        case .image, .file: return true
        }
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            content
                .frame(maxWidth: .infinity, maxHeight: 110, alignment: .leading)
            if entry.type == .text, let text = entry.text {
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .padding(5)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Copy text")
                .accessibilityLabel("Copy text")
                .padding(6)
            }
        }
        .background(Color.primary.opacity(0.03))
    }

    @ViewBuilder
    private var content: some View {
        switch entry.type {
        case .text:
            ScrollView(.vertical) {
                Text(entry.text ?? "")
                    .font(entry.isURL ? typography.previewProse : typography.preview)
                    .foregroundStyle(.primary.opacity(0.85))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .accessibilityLabel("Preview")
        case .image:
            PreviewImage(entry: entry)
                .padding(6)
        case .file:
            VStack(alignment: .leading, spacing: 4) {
                Label(entry.fileName ?? "File", systemImage: "doc")
                    .font(typography.primary.weight(.medium))
                if let url = entry.fileURL {
                    Text(url.path)
                        .font(typography.secondary.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .textSelection(.enabled)
                }
            }
            .padding(12)
            .accessibilityElement(children: .combine)
        }
    }
}

private struct PreviewImage: View {
    let entry: ClipboardEntry

    @EnvironmentObject private var store: ClipboardStore
    @State private var image: NSImage?
    @State private var isLoading = true

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            } else if isLoading {
                ProgressView().controlSize(.small)
            } else {
                Image(systemName: "photo").foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("Image preview")
        .task(id: entry.id) {
            image = await store.loadImage(for: entry)
            isLoading = false
        }
    }
}
