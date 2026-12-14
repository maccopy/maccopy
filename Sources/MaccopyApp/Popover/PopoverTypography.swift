import MaccopyCore
import SwiftUI

struct PopoverTypography {
    let scale: TextScale

    private func size(_ base: Double) -> CGFloat { CGFloat(scale.scaled(base)) }

    var primary: Font { .system(size: size(13)) }
    var secondary: Font { .system(size: size(11)) }
    var sectionHeader: Font { .system(size: size(11), weight: .semibold) }
    var shortcut: Font { .system(size: size(11)).monospacedDigit() }
    var preview: Font { .system(size: size(12), design: .monospaced) }
    var previewProse: Font { .system(size: size(12)) }
    var emptyTitle: Font { .system(size: size(15), weight: .semibold) }
    var emptyBody: Font { .system(size: size(12)) }
    var emptySymbol: Font { .system(size: size(30), weight: .light) }
    var glyphColumn: CGFloat { size(PopoverMetrics.glyphColumnWidth) }
}

private struct PopoverTypographyKey: EnvironmentKey {
    static let defaultValue = PopoverTypography(scale: .standard)
}

extension EnvironmentValues {
    var popoverTypography: PopoverTypography {
        get { self[PopoverTypographyKey.self] }
        set { self[PopoverTypographyKey.self] = newValue }
    }
}
