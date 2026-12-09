import Foundation

/// Axis-aligned rectangle inside a packing bin (local millimeter coordinates).
struct BinRect: Equatable {
    var xMm: Double
    var yMm: Double
    var width: Double
    var height: Double

    var minX: Double { xMm }
    var minY: Double { yMm }
    var maxX: Double { xMm + width }
    var maxY: Double { yMm + height }
    var area: Double { max(0.0, width) * max(0.0, height) }

    func isContained(in outer: BinRect, epsilon: Double) -> Bool {
        minX >= outer.minX - epsilon &&
        minY >= outer.minY - epsilon &&
        maxX <= outer.maxX + epsilon &&
        maxY <= outer.maxY + epsilon
    }
}

enum PlacementMetric {
    case bestShortSideFit
    case bestAreaFit
}

struct PlacementCandidate {
    let rect: BinRect
    let trimWidth: Double
    let trimHeight: Double
    let isRotated90: Bool
    let primaryScore: Double
    let secondaryScore: Double
}

/// Maximal free-rectangles bin engine supporting BSSF/BAF scoring and pruning.
struct FreeRectBin {
    static let fitEpsilon: Double = 1e-6
    private(set) var freeRects: [BinRect]

    init(size: SizeMm) {
        freeRects = [BinRect(xMm: 0.0, yMm: 0.0, width: size.width, height: size.height)]
    }

    func bestPlacement(
        trimWidth: Double,
        trimHeight: Double,
        gap: Double,
        allowRotation: Bool,
        metric: PlacementMetric
    ) -> PlacementCandidate? {
        var orientations = [(w: trimWidth, h: trimHeight, rotated: false)]
        if allowRotation && abs(trimWidth - trimHeight) > 1e-4 {
            orientations.append((w: trimHeight, h: trimWidth, rotated: true))
        }

        var best: PlacementCandidate?
        for free in freeRects {
            for orient in orientations {
                let boxW = orient.w + gap
                let boxH = orient.h + gap
                guard boxW <= free.width + Self.fitEpsilon,
                      boxH <= free.height + Self.fitEpsilon else {
                    continue
                }
                let leftoverH = max(0.0, free.width - boxW)
                let leftoverV = max(0.0, free.height - boxH)
                let shortFit = min(leftoverH, leftoverV)
                let longFit = max(leftoverH, leftoverV)
                let primary = metric == .bestShortSideFit ? shortFit : (free.area - boxW * boxH)
                let secondary = metric == .bestShortSideFit ? longFit : shortFit

                let cand = PlacementCandidate(
                    rect: BinRect(xMm: free.minX, yMm: free.minY, width: boxW, height: boxH),
                    trimWidth: orient.w, trimHeight: orient.h, isRotated90: orient.rotated,
                    primaryScore: primary, secondaryScore: secondary
                )
                if isBetter(cand, than: best) { best = cand }
            }
        }
        return best
    }

    mutating func subtract(placed: BinRect) {
        let eps = Self.fitEpsilon
        var next: [BinRect] = []
        next.reserveCapacity(freeRects.count + 4)

        for free in freeRects {
            let overlaps = placed.minX < free.maxX - eps && placed.maxX > free.minX + eps &&
                placed.minY < free.maxY - eps && placed.maxY > free.minY + eps
            guard overlaps else {
                next.append(free)
                continue
            }
            if placed.minX > free.minX + eps {
                next.append(BinRect(
                    xMm: free.minX, yMm: free.minY, width: placed.minX - free.minX, height: free.height
                ))
            }
            if placed.maxX < free.maxX - eps {
                next.append(BinRect(
                    xMm: placed.maxX, yMm: free.minY, width: free.maxX - placed.maxX, height: free.height
                ))
            }
            if placed.minY > free.minY + eps {
                next.append(BinRect(xMm: free.minX, yMm: free.minY, width: free.width, height: placed.minY - free.minY))
            }
            if placed.maxY < free.maxY - eps {
                next.append(BinRect(
                    xMm: free.minX, yMm: placed.maxY, width: free.width, height: free.maxY - placed.maxY
                ))
            }
        }
        freeRects = pruneContained(next)
    }

    private func pruneContained(_ candidates: [BinRect]) -> [BinRect] {
        let eps = Self.fitEpsilon
        var pruned: [BinRect] = []
        pruned.reserveCapacity(candidates.count)
        for idx in candidates.indices {
            let rect = candidates[idx]
            var contained = false
            for otherIdx in candidates.indices where otherIdx != idx {
                let other = candidates[otherIdx]
                if rect.isContained(in: other, epsilon: eps) {
                    if other.isContained(in: rect, epsilon: eps) && otherIdx > idx { continue }
                    contained = true
                    break
                }
            }
            if !contained { pruned.append(rect) }
        }
        return pruned
    }

    private func isBetter(_ candidate: PlacementCandidate, than current: PlacementCandidate?) -> Bool {
        guard let current else { return true }
        if abs(candidate.primaryScore - current.primaryScore) > Self.fitEpsilon {
            return candidate.primaryScore < current.primaryScore
        }
        if abs(candidate.secondaryScore - current.secondaryScore) > Self.fitEpsilon {
            return candidate.secondaryScore < current.secondaryScore
        }
        if abs(candidate.rect.minY - current.rect.minY) > Self.fitEpsilon {
            return candidate.rect.minY < current.rect.minY
        }
        return candidate.rect.minX < current.rect.minX
    }
}
