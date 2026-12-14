import Foundation

public struct TextScale: Equatable, Sendable {
    public static let basePointSize = 13.0
    public static let supportedPointSizes: ClosedRange<Double> = 11...20
    public static let standard = TextScale(pointSize: basePointSize)

    public let pointSize: Double

    public init(pointSize: Double) {
        self.pointSize = min(max(pointSize, Self.supportedPointSizes.lowerBound), Self.supportedPointSizes.upperBound)
    }

    public var factor: Double { pointSize / Self.basePointSize }

    public func scaled(_ value: Double) -> Double {
        (value * factor).rounded()
    }
}

public enum PopoverMetrics {
    public static let width = 400.0
    public static let height = 540.0
    public static let cornerRadius = 12.0
    public static let comfortableRowHeight = 36.0
    public static let compactRowHeight = 28.0
    public static let glyphColumnWidth = 28.0
    public static let quickPasteSlots = 9

    public static func minimumRowHeight(density: RowDensityPreference, scale: TextScale) -> Double {
        let base = density == .compact ? compactRowHeight : comfortableRowHeight
        return max(base, scale.scaled(base))
    }

    public static let previewCharacterThreshold = 60
}
