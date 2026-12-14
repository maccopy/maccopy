import MaccopyCore
import SwiftUI

struct QuickPasteShortcuts: View {
    let itemCount: Int
    let onPaste: (Int) -> Void

    var body: some View {
        ZStack {
            ForEach(0..<min(itemCount, PopoverMetrics.quickPasteSlots), id: \.self) { index in
                let number = index + 1
                Button("Paste item \(number)") { onPaste(index) }
                    .keyboardShortcut(KeyEquivalent(Character(String(number))), modifiers: .command)
            }
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }
}
