import CoreGraphics
import Foundation

public struct ScreenGeometry: Equatable, Sendable {
    public let frame: CGRect
    public let visibleFrame: CGRect

    public init(frame: CGRect, visibleFrame: CGRect) {
        self.frame = frame
        self.visibleFrame = visibleFrame
    }
}

public enum PopoverTrigger: Equatable, Sendable {
    case statusItem
    case shortcut
}

public enum PopoverPlacement {
    private static let edgeInset: CGFloat = 24
    private static let menuBarBandHeight: CGFloat = 50

    public static func anchorPoint(
        trigger: PopoverTrigger,
        cursor: CGPoint,
        statusItemFrame: CGRect?,
        screens: [ScreenGeometry]
    ) -> CGPoint? {
        guard let target = screen(under: cursor, in: screens) else { return nil }
        let visible = target.visibleFrame

        let iconScreen = statusItemFrame.flatMap { icon in
            screens.first { showsInMenuBar(icon, of: $0) }
        }

        guard let icon = statusItemFrame, let iconScreen else {
            let x = trigger == .statusItem ? cursor.x : visible.maxX
            return CGPoint(x: inset(x, within: visible), y: visible.maxY)
        }

        if iconScreen == target {
            return CGPoint(x: icon.midX, y: min(icon.minY, visible.maxY))
        }

        let distanceFromRightEdge = iconScreen.frame.maxX - icon.midX
        return CGPoint(x: inset(visible.maxX - distanceFromRightEdge, within: visible), y: visible.maxY)
    }

    private static func screen(under point: CGPoint, in screens: [ScreenGeometry]) -> ScreenGeometry? {
        screens.first { contains(point, in: $0.frame) }
            ?? screens.min { distance(from: point, to: $0.frame) < distance(from: point, to: $1.frame) }
    }

    private static func contains(_ point: CGPoint, in frame: CGRect) -> Bool {
        point.x >= frame.minX && point.x < frame.maxX && point.y > frame.minY && point.y <= frame.maxY
    }

    private static func distance(from point: CGPoint, to frame: CGRect) -> CGFloat {
        let horizontal = max(frame.minX - point.x, 0, point.x - frame.maxX)
        let vertical = max(frame.minY - point.y, 0, point.y - frame.maxY)
        return hypot(horizontal, vertical)
    }

    private static func showsInMenuBar(_ icon: CGRect, of screen: ScreenGeometry) -> Bool {
        let center = CGPoint(x: icon.midX, y: icon.midY)
        return contains(center, in: screen.frame) && center.y >= screen.frame.maxY - menuBarBandHeight
    }

    private static func inset(_ x: CGFloat, within frame: CGRect) -> CGFloat {
        min(max(x, frame.minX + edgeInset), frame.maxX - edgeInset)
    }
}
