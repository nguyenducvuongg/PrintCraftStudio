import Foundation
import PrintCraftCore

/// Output from generating cut marks for a single layout sheet.
public struct CutMarkOutput: Sendable, Equatable, Hashable {
    public let segments: [CutMarkSegmentMm]
    public let straightCutLineCount: Int

    public init(segments: [CutMarkSegmentMm], straightCutLineCount: Int) {
        self.segments = segments
        self.straightCutLineCount = straightCutLineCount
    }
}

private enum CutMarkAxis {
    case vertical
    case horizontal

    func primaryMin(_ rect: RectMm) -> Double { self == .vertical ? rect.minX : rect.minY }
    func primaryMax(_ rect: RectMm) -> Double { self == .vertical ? rect.maxX : rect.maxY }
    func crossMin(_ rect: RectMm) -> Double { self == .vertical ? rect.minY : rect.minX }
    func crossMax(_ rect: RectMm) -> Double { self == .vertical ? rect.maxY : rect.maxX }
    func crossExtent(_ size: SizeMm) -> Double { self == .vertical ? size.height : size.width }

    func point(primary: Double, cross: Double) -> PointMm {
        self == .vertical ? PointMm(xMm: primary, yMm: cross) : PointMm(xMm: cross, yMm: primary)
    }
}

private struct CutMarkSpan: Equatable {
    var start: Double
    var end: Double
}

private enum CutMarkSpanGeometry {
    static let mergeEpsilonMm: Double = 0.01
    static let interiorEpsilonMm: Double = 1e-4

    static func uniqueAxisCoords(
        _ rawValues: [Double],
        lowerBound: Double,
        upperBound: Double
    ) -> [Double] {
        let sorted = rawValues
            .filter { $0 > lowerBound + mergeEpsilonMm && $0 < upperBound - mergeEpsilonMm }
            .sorted()
        var unique: [Double] = []
        for value in sorted {
            if let last = unique.last, abs(value - last) <= mergeEpsilonMm { continue }
            unique.append(value)
        }
        return unique
    }

    static func blockingSpans(axis: CutMarkAxis, coord: Double, slots: [PlacedPhotoSlot]) -> [CutMarkSpan] {
        slots.compactMap { slot -> CutMarkSpan? in
            guard axis.primaryMin(slot.frameMm) + interiorEpsilonMm < coord,
                  coord < axis.primaryMax(slot.frameMm) - interiorEpsilonMm else {
                return nil
            }
            return CutMarkSpan(start: axis.crossMin(slot.frameMm), end: axis.crossMax(slot.frameMm))
        }
    }

    static func clusterAxisArms(
        _ arms: [(coord: Double, span: CutMarkSpan)]
    ) -> [(coord: Double, spans: [CutMarkSpan])] {
        let valid = arms
            .filter { $0.span.end - $0.span.start > mergeEpsilonMm }
            .sorted { $0.coord < $1.coord }
        var clusters: [(coord: Double, spans: [CutMarkSpan])] = []
        for arm in valid {
            if let lastIdx = clusters.indices.last,
               abs(arm.coord - clusters[lastIdx].coord) <= mergeEpsilonMm {
                clusters[lastIdx].spans.append(arm.span)
            } else {
                clusters.append((arm.coord, [arm.span]))
            }
        }
        return clusters
    }

    static func mergeSpans(_ spans: [CutMarkSpan]) -> [CutMarkSpan] {
        let sorted = spans
            .filter { $0.end - $0.start > mergeEpsilonMm }
            .sorted { $0.start != $1.start ? $0.start < $1.start : $0.end < $1.end }
        var merged: [CutMarkSpan] = []
        for span in sorted {
            if let lastIdx = merged.indices.last, span.start <= merged[lastIdx].end + mergeEpsilonMm {
                merged[lastIdx].end = max(merged[lastIdx].end, span.end)
            } else {
                merged.append(span)
            }
        }
        return merged
    }

    static func subtractAndMergeSpans(
        from initial: [CutMarkSpan],
        blocking: [CutMarkSpan]
    ) -> [CutMarkSpan] {
        var remaining = mergeSpans(initial)
        for blocker in mergeSpans(blocking) {
            var next: [CutMarkSpan] = []
            for span in remaining {
                if blocker.end <= span.start + interiorEpsilonMm ||
                    blocker.start >= span.end - interiorEpsilonMm {
                    next.append(span)
                    continue
                }
                if blocker.start > span.start + mergeEpsilonMm {
                    next.append(CutMarkSpan(start: span.start, end: blocker.start))
                }
                if blocker.end < span.end - mergeEpsilonMm {
                    next.append(CutMarkSpan(start: blocker.end, end: span.end))
                }
            }
            remaining = next
        }
        return mergeSpans(remaining)
    }
}

/// Generates non-intrusive, deduplicated manual cut guides across all 4 `CutLineStyle` modes.
public enum CutMarksGenerator: Sendable {
    private static let maxMarginTickLengthMm: Double = 4.0
    private static let cornerTickLengthMm: Double = 2.5

    /// Generates cut mark segments and straight cut line count for a sheet.
    public static func generate(
        slots: [PlacedPhotoSlot],
        paperDimensionsMm: SizeMm,
        config: LayoutSheetConfiguration
    ) -> CutMarkOutput {
        guard config.hasCutLines, !slots.isEmpty else {
            return CutMarkOutput(segments: [], straightCutLineCount: 0)
        }

        let xCoords = CutMarkSpanGeometry.uniqueAxisCoords(
            slots.flatMap { [$0.frameMm.minX, $0.frameMm.maxX] },
            lowerBound: 0.0,
            upperBound: paperDimensionsMm.width
        )
        let yCoords = CutMarkSpanGeometry.uniqueAxisCoords(
            slots.flatMap { [$0.frameMm.minY, $0.frameMm.maxY] },
            lowerBound: 0.0,
            upperBound: paperDimensionsMm.height
        )

        switch config.cutLineStyle {
        case .marginTicks:
            let segments = generateMarginTicks(
                slots: slots, paperSize: paperDimensionsMm,
                xCoords: xCoords, yCoords: yCoords, assignOrderHints: config.manualCutOptimization
            )
            return CutMarkOutput(segments: segments, straightCutLineCount: xCoords.count + yCoords.count)

        case .fullThroughLines:
            let segments = generateAxisLines(
                slots: slots, paperSize: paperDimensionsMm, xCoords: xCoords, yCoords: yCoords,
                kind: .fullThrough, spanToEdges: true, assignOrderHints: config.manualCutOptimization
            )
            return CutMarkOutput(segments: segments, straightCutLineCount: segments.count)

        case .sharedCutLines:
            let segments = generateAxisLines(
                slots: slots, paperSize: paperDimensionsMm, xCoords: xCoords, yCoords: yCoords,
                kind: .sharedSeam, spanToEdges: false, assignOrderHints: config.manualCutOptimization
            )
            return CutMarkOutput(segments: segments, straightCutLineCount: segments.count)

        case .cornerTicks:
            let segments = generateCornerTicks(slots: slots, paperSize: paperDimensionsMm)
            return CutMarkOutput(segments: segments, straightCutLineCount: xCoords.count + yCoords.count)
        }
    }

    public static func generateSegments(
        slots: [PlacedPhotoSlot],
        paperDimensionsMm: SizeMm,
        config: LayoutSheetConfiguration
    ) -> [CutMarkSegmentMm] {
        generate(slots: slots, paperDimensionsMm: paperDimensionsMm, config: config).segments
    }

    // MARK: - Margin Ticks

    private static func generateMarginTicks(
        slots: [PlacedPhotoSlot],
        paperSize: SizeMm,
        xCoords: [Double],
        yCoords: [Double],
        assignOrderHints: Bool
    ) -> [CutMarkSegmentMm] {
        var result: [CutMarkSegmentMm] = []
        var nextHint = 1
        appendMarginTicks(
            axis: .vertical, coords: xCoords, slots: slots, paperSize: paperSize,
            assignOrderHints: assignOrderHints, nextHint: &nextHint, into: &result
        )
        appendMarginTicks(
            axis: .horizontal, coords: yCoords, slots: slots, paperSize: paperSize,
            assignOrderHints: assignOrderHints, nextHint: &nextHint, into: &result
        )
        return result
    }

    private static func appendMarginTicks(
        axis: CutMarkAxis,
        coords: [Double],
        slots: [PlacedPhotoSlot],
        paperSize: SizeMm,
        assignOrderHints: Bool,
        nextHint: inout Int,
        into result: inout [CutMarkSegmentMm]
    ) {
        let eps = CutMarkSpanGeometry.interiorEpsilonMm
        let mergeEps = CutMarkSpanGeometry.mergeEpsilonMm
        let crossLen = axis.crossExtent(paperSize)

        for coord in coords {
            let hint: Int? = assignOrderHints ? nextHint : nil
            let bleedSlots = slots.filter {
                axis.primaryMin($0.bleedFrameMm) - eps <= coord && coord <= axis.primaryMax($0.bleedFrameMm) + eps
            }
            let trimSlots = slots.filter {
                axis.primaryMin($0.frameMm) - eps <= coord && coord <= axis.primaryMax($0.frameMm) + eps
            }

            let startBleed = bleedSlots.map { axis.crossMin($0.bleedFrameMm) }.min() ?? crossLen
            let startTrim = trimSlots.map { axis.crossMin($0.frameMm) }.min() ?? crossLen
            let startExtent = marginTickExtent(bleedDistance: startBleed, trimDistance: startTrim)
            var emitted = false
            if startExtent > mergeEps {
                result.append(CutMarkSegmentMm(
                    startMm: axis.point(primary: coord, cross: 0.0),
                    endMm: axis.point(primary: coord, cross: startExtent),
                    kind: .marginTick, cutOrderHint: hint
                ))
                emitted = true
            }

            let endBleed = bleedSlots.map { axis.crossMax($0.bleedFrameMm) }.max() ?? 0.0
            let endTrim = trimSlots.map { axis.crossMax($0.frameMm) }.max() ?? 0.0
            let endExtent = marginTickExtent(
                bleedDistance: crossLen - endBleed, trimDistance: crossLen - endTrim
            )
            if endExtent > mergeEps {
                result.append(CutMarkSegmentMm(
                    startMm: axis.point(primary: coord, cross: crossLen - endExtent),
                    endMm: axis.point(primary: coord, cross: crossLen),
                    kind: .marginTick, cutOrderHint: hint
                ))
                emitted = true
            }
            if emitted, assignOrderHints { nextHint += 1 }
        }
    }

    private static func marginTickExtent(bleedDistance: Double, trimDistance: Double) -> Double {
        let mergeEps = CutMarkSpanGeometry.mergeEpsilonMm
        guard bleedDistance > mergeEps else { return 0.0 }
        if abs(bleedDistance - trimDistance) <= mergeEps && bleedDistance > 1.5 {
            return min(maxMarginTickLengthMm, bleedDistance - 1.0)
        }
        return min(maxMarginTickLengthMm, bleedDistance)
    }

    // MARK: - Full Through & Shared Seam Lines

    private static func generateAxisLines(
        slots: [PlacedPhotoSlot],
        paperSize: SizeMm,
        xCoords: [Double],
        yCoords: [Double],
        kind: CutMarkSegmentKind,
        spanToEdges: Bool,
        assignOrderHints: Bool
    ) -> [CutMarkSegmentMm] {
        var result: [CutMarkSegmentMm] = []
        var nextHint = 1
        appendAxisLines(
            axis: .vertical, coords: xCoords, slots: slots, paperSize: paperSize,
            kind: kind, spanToEdges: spanToEdges, assignOrderHints: assignOrderHints,
            nextHint: &nextHint, into: &result
        )
        appendAxisLines(
            axis: .horizontal, coords: yCoords, slots: slots, paperSize: paperSize,
            kind: kind, spanToEdges: spanToEdges, assignOrderHints: assignOrderHints,
            nextHint: &nextHint, into: &result
        )
        return result
    }

    private static func appendAxisLines(
        axis: CutMarkAxis,
        coords: [Double],
        slots: [PlacedPhotoSlot],
        paperSize: SizeMm,
        kind: CutMarkSegmentKind,
        spanToEdges: Bool,
        assignOrderHints: Bool,
        nextHint: inout Int,
        into result: inout [CutMarkSegmentMm]
    ) {
        let mergeEps = CutMarkSpanGeometry.mergeEpsilonMm
        let crossLen = axis.crossExtent(paperSize)
        for coord in coords {
            let base: CutMarkSpan?
            if spanToEdges {
                base = CutMarkSpan(start: 0.0, end: crossLen)
            } else {
                let touching = slots.filter {
                    abs(axis.primaryMin($0.frameMm) - coord) <= mergeEps ||
                    abs(axis.primaryMax($0.frameMm) - coord) <= mergeEps
                }
                if let minCross = touching.map({ axis.crossMin($0.frameMm) }).min(),
                   let maxCross = touching.map({ axis.crossMax($0.frameMm) }).max(),
                   maxCross - minCross > mergeEps {
                    base = CutMarkSpan(start: minCross, end: maxCross)
                } else {
                    base = nil
                }
            }
            guard let initialSpan = base else { continue }

            let blocking = CutMarkSpanGeometry.blockingSpans(axis: axis, coord: coord, slots: slots)
            for span in CutMarkSpanGeometry.subtractAndMergeSpans(from: [initialSpan], blocking: blocking) {
                let hint: Int? = assignOrderHints ? nextHint : nil
                if assignOrderHints { nextHint += 1 }
                result.append(CutMarkSegmentMm(
                    startMm: axis.point(primary: coord, cross: span.start),
                    endMm: axis.point(primary: coord, cross: span.end),
                    kind: kind, cutOrderHint: hint
                ))
            }
        }
    }

    // MARK: - Corner Ticks

    private static func generateCornerTicks(
        slots: [PlacedPhotoSlot],
        paperSize: SizeMm
    ) -> [CutMarkSegmentMm] {
        var horizontalArms: [(coord: Double, span: CutMarkSpan)] = []
        var verticalArms: [(coord: Double, span: CutMarkSpan)] = []

        for slot in slots {
            let rect = slot.frameMm
            let leftStart = max(0.0, rect.minX - cornerTickLengthMm)
            let rightEnd = min(paperSize.width, rect.maxX + cornerTickLengthMm)
            let topStart = max(0.0, rect.minY - cornerTickLengthMm)
            let bottomEnd = min(paperSize.height, rect.maxY + cornerTickLengthMm)

            horizontalArms.append((rect.minY, CutMarkSpan(start: leftStart, end: rect.minX)))
            horizontalArms.append((rect.minY, CutMarkSpan(start: rect.maxX, end: rightEnd)))
            horizontalArms.append((rect.maxY, CutMarkSpan(start: leftStart, end: rect.minX)))
            horizontalArms.append((rect.maxY, CutMarkSpan(start: rect.maxX, end: rightEnd)))

            verticalArms.append((rect.minX, CutMarkSpan(start: topStart, end: rect.minY)))
            verticalArms.append((rect.minX, CutMarkSpan(start: rect.maxY, end: bottomEnd)))
            verticalArms.append((rect.maxX, CutMarkSpan(start: topStart, end: rect.minY)))
            verticalArms.append((rect.maxX, CutMarkSpan(start: rect.maxY, end: bottomEnd)))
        }

        var segments: [CutMarkSegmentMm] = []
        appendCornerClusters(axis: .vertical, arms: verticalArms, slots: slots, into: &segments)
        appendCornerClusters(axis: .horizontal, arms: horizontalArms, slots: slots, into: &segments)
        return segments
    }

    private static func appendCornerClusters(
        axis: CutMarkAxis,
        arms: [(coord: Double, span: CutMarkSpan)],
        slots: [PlacedPhotoSlot],
        into segments: inout [CutMarkSegmentMm]
    ) {
        for (coord, spans) in CutMarkSpanGeometry.clusterAxisArms(arms) {
            let blocking = CutMarkSpanGeometry.blockingSpans(axis: axis, coord: coord, slots: slots)
            let merged = CutMarkSpanGeometry.mergeSpans(spans)
            for span in CutMarkSpanGeometry.subtractAndMergeSpans(from: merged, blocking: blocking) {
                segments.append(CutMarkSegmentMm(
                    startMm: axis.point(primary: coord, cross: span.start),
                    endMm: axis.point(primary: coord, cross: span.end),
                    kind: .cornerTick
                ))
            }
        }
    }
}
