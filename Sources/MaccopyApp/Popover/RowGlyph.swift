import AppKit
import MaccopyCore
import SwiftUI

struct RowGlyph: View {
    let entry: ClipboardEntry
    let isSelected: Bool

    @EnvironmentObject private var store: ClipboardStore
    @EnvironmentObject private var preferences: PreferencesManager
    @Environment(\.popoverTypography) private var typography
    @State private var thumbnail: NSImage?
    @State private var isLoadingThumbnail = true
    @State private var favicon: NSImage?

    private var tint: Color { isSelected ? .white.opacity(0.9) : .secondary }

    var body: some View {
        content
            .frame(width: typography.glyphColumn, height: typography.glyphColumn)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        switch entry.type {
        case .image:
            imageGlyph
        case .file:
            Image(nsImage: fileIcon)
                .resizable()
                .scaledToFit()
        case .text where entry.isURL:
            linkGlyph
        case .text:
            symbol(Self.textSymbol(for: entry.text ?? ""))
        }
    }

    private var imageGlyph: some View {
        Group {
            if let thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            } else if isLoadingThumbnail {
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.primary.opacity(0.08))
                    .overlay(ProgressView().controlSize(.small))
            } else {
                symbol("photo")
            }
        }
        .frame(width: typography.glyphColumn, height: typography.glyphColumn)
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .task(id: entry.id) {
            thumbnail = await store.loadImage(for: entry)
            isLoadingThumbnail = false
        }
    }

    private var linkGlyph: some View {
        Group {
            if let favicon {
                Image(nsImage: favicon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
            } else {
                symbol("link")
            }
        }
        .task(id: "\(preferences.linkPreviewsEnabled)|\(entry.linkPreview?.faviconURL ?? "")") {
            guard preferences.linkPreviewsEnabled, let url = entry.linkPreview?.faviconURL else {
                favicon = nil
                return
            }
            favicon = await loadFaviconImage(from: url)
        }
    }

    private var fileIcon: NSImage {
        if let url = entry.fileURL, FileManager.default.fileExists(atPath: url.path) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
        return NSWorkspace.shared.icon(for: .data)
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(typography.primary)
            .foregroundStyle(tint)
    }

    static func textSymbol(for text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.range(of: "^#[0-9A-Fa-f]{6}$", options: .regularExpression) != nil { return "paintpalette" }
        if trimmed.contains("{") || trimmed.contains(";") || trimmed.contains("=>") { return "chevron.left.forwardslash.chevron.right" }
        return "text.alignleft"
    }
}
