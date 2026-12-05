import Foundation
import PrintCraftCore

/// Physical millimeter/point conversion constants and helpers.
public enum UnitConverter: Sendable {
    public static let pointsPerMm: Double = 72.0 / 25.4
    public static let mmPerPoint: Double = 25.4 / 72.0
    public static let mmPerCm: Double = 10.0

    public static func mmToPt(_ mm: Double) -> Double {
        mm * pointsPerMm
    }

    public static func ptToMm(_ pt: Double) -> Double {
        pt * mmPerPoint
    }

    public static func cmToMm(_ cm: Double) -> Double {
        cm * mmPerCm
    }

    public static func mmToCm(_ mm: Double) -> Double {
        mm / mmPerCm
    }
}

/// 2D point expressed in physical millimeters from the top-left of the sheet.
public struct PointMm: Sendable, Codable, Equatable, Hashable {
    public static let zero = PointMm(xMm: 0.0, yMm: 0.0)

    public var xMm: Double
    public var yMm: Double

    public init(xMm: Double, yMm: Double) {
        self.xMm = xMm
        self.yMm = yMm
    }
}

/// 2D physical size expressed in millimeters.
public struct SizeMm: Sendable, Codable, Equatable, Hashable {
    public var width: Double
    public var height: Double

    public var areaMm2: Double {
        max(0.0, width) * max(0.0, height)
    }

    public var swapped: SizeMm {
        SizeMm(width: height, height: width)
    }

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}

/// Edge margins expressed in millimeters.
public struct EdgeInsetsMm: Sendable, Codable, Equatable, Hashable {
    public static let zero = EdgeInsetsMm(all: 0.0)

    public var top: Double
    public var left: Double
    public var bottom: Double
    public var right: Double

    public var horizontalTotal: Double { left + right }
    public var verticalTotal: Double { top + bottom }

    public init(top: Double, left: Double, bottom: Double, right: Double) {
        self.top = top
        self.left = left
        self.bottom = bottom
        self.right = right
    }

    public init(all value: Double) {
        self.top = value
        self.left = value
        self.bottom = value
        self.right = value
    }

    public init(horizontal: Double = 0.0, vertical: Double = 0.0) {
        self.top = vertical
        self.left = horizontal
        self.bottom = vertical
        self.right = horizontal
    }
}

/// Semantic kind of a generated cut mark segment.
public enum CutMarkSegmentKind: String, Sendable, Codable, Equatable, Hashable {
    case marginTick
    case fullThrough
    case sharedSeam
    case cornerTick
}

/// Single cut mark segment on a sheet in millimeter coordinates.
public struct CutMarkSegmentMm: Sendable, Codable, Equatable, Hashable {
    public let startMm: PointMm
    public let endMm: PointMm
    public let kind: CutMarkSegmentKind
    public let cutOrderHint: Int?

    public init(
        startMm: PointMm,
        endMm: PointMm,
        kind: CutMarkSegmentKind,
        cutOrderHint: Int? = nil
    ) {
        self.startMm = startMm
        self.endMm = endMm
        self.kind = kind
        self.cutOrderHint = cutOrderHint
    }
}

/// Axis-aligned rectangle in physical millimeters.
public struct RectMm: Sendable, Codable, Equatable, Hashable {
    public var origin: PointMm
    public var size: SizeMm

    public var minX: Double { origin.xMm }
    public var minY: Double { origin.yMm }
    public var maxX: Double { origin.xMm + size.width }
    public var maxY: Double { origin.yMm + size.height }
    public var midX: Double { origin.xMm + size.width * 0.5 }
    public var midY: Double { origin.yMm + size.height * 0.5 }
    public var width: Double { size.width }
    public var height: Double { size.height }
    public var areaMm2: Double { size.areaMm2 }

    public init(origin: PointMm, size: SizeMm) {
        self.origin = origin
        self.size = size
    }

    public init(xMm: Double, yMm: Double, width: Double, height: Double) {
        self.origin = PointMm(xMm: xMm, yMm: yMm)
        self.size = SizeMm(width: width, height: height)
    }

    public func expanded(top: Double, left: Double, bottom: Double, right: Double) -> RectMm {
        RectMm(
            xMm: minX - left,
            yMm: minY - top,
            width: max(0.0, width + left + right),
            height: max(0.0, height + top + bottom)
        )
    }

    public func inset(by insets: EdgeInsetsMm) -> RectMm {
        RectMm(
            xMm: minX + insets.left,
            yMm: minY + insets.top,
            width: max(0.0, width - insets.horizontalTotal),
            height: max(0.0, height - insets.verticalTotal)
        )
    }

    public func intersects(_ other: RectMm, epsilon: Double = 1e-4) -> Bool {
        minX < other.maxX - epsilon &&
        maxX > other.minX + epsilon &&
        minY < other.maxY - epsilon &&
        maxY > other.minY + epsilon
    }

    /// Returns `true` only when the cut mark segment enters the strict interior
    /// `(minX + epsilon ..< maxX - epsilon) x (minY + epsilon ..< maxY - epsilon)`.
    public func strictlyContainsInterior(segment: CutMarkSegmentMm, epsilon: Double = 1e-4) -> Bool {
        guard width > epsilon * 2.0, height > epsilon * 2.0 else { return false }
        let ixMin = minX + epsilon
        let ixMax = maxX - epsilon
        let iyMin = minY + epsilon
        let iyMax = maxY - epsilon

        if abs(segment.startMm.xMm - segment.endMm.xMm) <= epsilon {
            let coordX = (segment.startMm.xMm + segment.endMm.xMm) * 0.5
            guard coordX > ixMin && coordX < ixMax else { return false }
            let segMinY = min(segment.startMm.yMm, segment.endMm.yMm)
            let segMaxY = max(segment.startMm.yMm, segment.endMm.yMm)
            return min(segMaxY, iyMax) > max(segMinY, iyMin)
        }

        if abs(segment.startMm.yMm - segment.endMm.yMm) <= epsilon {
            let coordY = (segment.startMm.yMm + segment.endMm.yMm) * 0.5
            guard coordY > iyMin && coordY < iyMax else { return false }
            let segMinX = min(segment.startMm.xMm, segment.endMm.xMm)
            let segMaxX = max(segment.startMm.xMm, segment.endMm.xMm)
            return min(segMaxX, ixMax) > max(segMinX, ixMin)
        }

        return segmentIntersectsInteriorLiangBarsky(
            start: segment.startMm,
            end: segment.endMm,
            bounds: (ixMin, ixMax, iyMin, iyMax)
        )
    }

    private func segmentIntersectsInteriorLiangBarsky(
        start: PointMm,
        end: PointMm,
        bounds: (minX: Double, maxX: Double, minY: Double, maxY: Double)
    ) -> Bool {
        let deltaX = end.xMm - start.xMm
        let deltaY = end.yMm - start.yMm
        var tMin = 0.0
        var tMax = 1.0

        let edges: [(Double, Double)] = [
            (-deltaX, start.xMm - bounds.minX),
            (deltaX, bounds.maxX - start.xMm),
            (-deltaY, start.yMm - bounds.minY),
            (deltaY, bounds.maxY - start.yMm)
        ]

        for (proj, dist) in edges {
            if proj == 0.0 {
                if dist <= 0.0 { return false }
            } else {
                let ratio = dist / proj
                if proj < 0.0 { tMin = max(tMin, ratio) } else { tMax = min(tMax, ratio) }
                if tMin >= tMax { return false }
            }
        }
        return tMin < tMax
    }
}

/// Registry resolving physical paper dimensions in millimeters.
public enum PaperRegistry: Sendable {
    public static let minCustomDimensionMm: Double = 10.0
    public static let maxCustomDimensionMm: Double = 1500.0

    public static func resolveDimensions(
        for paperSize: PaperSize,
        customDimensionsMm: SizeMm? = nil
    ) throws -> SizeMm {
        switch paperSize {
        case .a4:
            return SizeMm(width: 210.0, height: 297.0)
        case .a5:
            return SizeMm(width: 148.0, height: 210.0)
        case .p10x15:
            return SizeMm(width: 100.0, height: 150.0)
        case .custom:
            guard let custom = customDimensionsMm,
                  custom.width.isFinite, custom.height.isFinite,
                  custom.width >= minCustomDimensionMm, custom.width <= maxCustomDimensionMm,
                  custom.height >= minCustomDimensionMm, custom.height <= maxCustomDimensionMm else {
                throw LayoutError.invalidPaperDimensions(
                    paperSize: paperSize,
                    widthMm: customDimensionsMm?.width,
                    heightMm: customDimensionsMm?.height
                )
            }
            return custom
        }
    }
}
