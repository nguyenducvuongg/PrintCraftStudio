import Foundation
import PrintCraftCore

enum ShelfOrientationPolicy {
    case minHeight
    case maxRowFill
}

/// Guillotine horizontal shelf-strip packer with optional MaxRects residual pass.
enum ShelfStripPacker {
    private struct ShelfRow {
        let yMm: Double
        let heightMm: Double
        var usedWidthMm: Double
    }

    private struct SizeKey: Hashable {
        let widthBits: UInt64
        let heightBits: UInt64

        init(widthMm: Double, heightMm: Double) {
            self.widthBits = widthMm.bitPattern
            self.heightBits = heightMm.bitPattern
        }
    }

    private struct SizeGroup {
        let widthMm: Double
        let heightMm: Double
        var entries: [(order: Int, occ: LayoutSolverSupport.SlotOccurrence)]
        var cursor: Int = 0

        var hasRemaining: Bool { cursor < entries.count }
        var frontOrder: Int { entries[cursor].order }

        mutating func popFront() -> LayoutSolverSupport.SlotOccurrence {
            let occ = entries[cursor].occ
            cursor += 1
            return occ
        }
    }

    static func pack(
        occurrences: [LayoutSolverSupport.SlotOccurrence],
        binSize: SizeMm,
        gap: Double,
        allowRotation: Bool,
        ordering: ItemSortOrdering,
        policy: ShelfOrientationPolicy,
        fillResidual: Bool
    ) -> PackingPlan {
        var groups = buildSizeGroups(from: ordering.sort(occurrences))
        var sheets: [[PlacedBox]] = []
        while !groups.isEmpty {
            sheets.append(packSingleSheet(
                groups: &groups, binSize: binSize, gap: gap,
                allowRotation: allowRotation, policy: policy, fillResidual: fillResidual
            ))
            groups.removeAll { !$0.hasRemaining }
        }
        return PackingPlan(sheets: sheets)
    }

    private static func buildSizeGroups(
        from sorted: [LayoutSolverSupport.SlotOccurrence]
    ) -> [SizeGroup] {
        var indexByKey: [SizeKey: Int] = [:]
        var groups: [SizeGroup] = []
        for (order, occ) in sorted.enumerated() {
            let key = SizeKey(widthMm: occ.item.photoWidthMm, heightMm: occ.item.photoHeightMm)
            if let existingIdx = indexByKey[key] {
                groups[existingIdx].entries.append((order: order, occ: occ))
            } else {
                indexByKey[key] = groups.count
                groups.append(SizeGroup(
                    widthMm: occ.item.photoWidthMm,
                    heightMm: occ.item.photoHeightMm,
                    entries: [(order: order, occ: occ)]
                ))
            }
        }
        return groups
    }

    private static func packSingleSheet(
        groups: inout [SizeGroup],
        binSize: SizeMm,
        gap: Double,
        allowRotation: Bool,
        policy: ShelfOrientationPolicy,
        fillResidual: Bool
    ) -> [PlacedBox] {
        var shelves: [ShelfRow] = []
        var boxes: [PlacedBox] = []
        var cursorY = 0.0
        var bin: FreeRectBin? = fillResidual ? FreeRectBin(size: binSize) : nil

        while true {
            if let fit = pickBestForExistingShelf(
                groups: groups, shelves: shelves, binWidth: binSize.width,
                gap: gap, allowRotation: allowRotation
            ) {
                let occ = groups[fit.groupIdx].popFront()
                let boxX = shelves[fit.shelfIdx].usedWidthMm
                let rowY = shelves[fit.shelfIdx].yMm
                shelves[fit.shelfIdx].usedWidthMm += fit.trimW + gap
                boxes.append(PlacedBox(
                    occurrence: occ, localX: boxX, localY: rowY,
                    trimWidth: fit.trimW, trimHeight: fit.trimH, isRotated90: fit.rotated
                ))
                bin?.subtract(placed: BinRect(
                    xMm: boxX, yMm: rowY, width: fit.trimW + gap, height: fit.trimH + gap
                ))
                continue
            }
            guard let row = pickOrientationForNewShelf(
                groups: groups, remainingHeight: binSize.height - cursorY,
                binWidth: binSize.width, gap: gap, allowRotation: allowRotation, policy: policy
            ) else { break }

            let occ = groups[row.groupIdx].popFront()
            shelves.append(ShelfRow(yMm: cursorY, heightMm: row.trimH + gap, usedWidthMm: row.trimW + gap))
            boxes.append(PlacedBox(
                occurrence: occ, localX: 0.0, localY: cursorY,
                trimWidth: row.trimW, trimHeight: row.trimH, isRotated90: row.rotated
            ))
            bin?.subtract(placed: BinRect(
                xMm: 0.0, yMm: cursorY, width: row.trimW + gap, height: row.trimH + gap
            ))
            cursorY += row.trimH + gap
        }

        if var activeBin = bin, groups.contains(where: \.hasRemaining) {
            appendResidualBoxes(
                groups: &groups, bin: &activeBin, boxes: &boxes,
                gap: gap, allowRotation: allowRotation
            )
        }
        return boxes
    }

    private static func pickBestForExistingShelf(
        groups: [SizeGroup],
        shelves: [ShelfRow],
        binWidth: Double,
        gap: Double,
        allowRotation: Bool
    ) -> (shelfIdx: Int, groupIdx: Int, trimW: Double, trimH: Double, rotated: Bool)? {
        let eps = FreeRectBin.fitEpsilon
        var best: (
            shelfIdx: Int, groupIdx: Int, order: Int,
            trimW: Double, trimH: Double, rotated: Bool, slack: Double
        )?
        for (shelfIdx, shelf) in shelves.enumerated() {
            let availW = binWidth - shelf.usedWidthMm
            guard availW > eps else { continue }
            for (groupIdx, group) in groups.enumerated() where group.hasRemaining {
                let order = group.frontOrder
                let canRotate = allowRotation && abs(group.widthMm - group.heightMm) > 1e-4
                let orientations = canRotate
                    ? [(group.widthMm, group.heightMm, false), (group.heightMm, group.widthMm, true)]
                    : [(group.widthMm, group.heightMm, false)]
                for (w, h, rot) in orientations
                where w + gap <= availW + eps && h + gap <= shelf.heightMm + eps {
                    let slack = shelf.heightMm - (h + gap)
                    if isBetterShelfFit(
                        slack: slack, shelfIdx: shelfIdx, order: order, than: best, epsilon: eps
                    ) {
                        best = (shelfIdx, groupIdx, order, w, h, rot, slack)
                    }
                }
            }
        }
        return best.map { ($0.shelfIdx, $0.groupIdx, $0.trimW, $0.trimH, $0.rotated) }
    }

    private static func isBetterShelfFit(
        slack: Double,
        shelfIdx: Int,
        order: Int,
        than current: (
            shelfIdx: Int, groupIdx: Int, order: Int,
            trimW: Double, trimH: Double, rotated: Bool, slack: Double
        )?,
        epsilon: Double
    ) -> Bool {
        guard let current else { return true }
        if abs(slack - current.slack) > epsilon { return slack < current.slack }
        if shelfIdx != current.shelfIdx { return shelfIdx < current.shelfIdx }
        return order < current.order
    }

    private static func pickOrientationForNewShelf(
        groups: [SizeGroup],
        remainingHeight: Double,
        binWidth: Double,
        gap: Double,
        allowRotation: Bool,
        policy: ShelfOrientationPolicy
    ) -> (groupIdx: Int, trimW: Double, trimH: Double, rotated: Bool)? {
        var bestOrder = Int.max
        var bestMatch: (groupIdx: Int, trimW: Double, trimH: Double, rotated: Bool)?

        for (groupIdx, group) in groups.enumerated() where group.hasRemaining {
            let order = group.frontOrder
            guard order < bestOrder else { continue }
            if let chosen = chooseOrientation(
                widthMm: group.widthMm, heightMm: group.heightMm,
                remainingHeight: remainingHeight, binWidth: binWidth,
                gap: gap, allowRotation: allowRotation, policy: policy
            ) {
                bestOrder = order
                bestMatch = (groupIdx, chosen.w, chosen.h, chosen.rotated)
            }
        }
        return bestMatch
    }

    private static func chooseOrientation(
        widthMm: Double,
        heightMm: Double,
        remainingHeight: Double,
        binWidth: Double,
        gap: Double,
        allowRotation: Bool,
        policy: ShelfOrientationPolicy
    ) -> (w: Double, h: Double, rotated: Bool)? {
        let eps = FreeRectBin.fitEpsilon
        var options: [(w: Double, h: Double, rotated: Bool)] = []
        if widthMm + gap <= binWidth + eps && heightMm + gap <= remainingHeight + eps {
            options.append((widthMm, heightMm, false))
        }
        if allowRotation && abs(widthMm - heightMm) > 1e-4,
           heightMm + gap <= binWidth + eps && widthMm + gap <= remainingHeight + eps {
            options.append((heightMm, widthMm, true))
        }
        return options.min { lhs, rhs in
            if policy == .maxRowFill {
                let lCols = Int(floor((binWidth + eps) / (lhs.w + gap)))
                let rCols = Int(floor((binWidth + eps) / (rhs.w + gap)))
                if lCols != rCols { return lCols > rCols }
            }
            return abs(lhs.h - rhs.h) > eps ? lhs.h < rhs.h : lhs.w > rhs.w
        }
    }

    private static func appendResidualBoxes(
        groups: inout [SizeGroup],
        bin: inout FreeRectBin,
        boxes: inout [PlacedBox],
        gap: Double,
        allowRotation: Bool
    ) {
        var orderedEntries: [(order: Int, groupIdx: Int)] = []
        for (groupIdx, group) in groups.enumerated() where group.hasRemaining {
            for idx in group.cursor..<group.entries.count {
                orderedEntries.append((group.entries[idx].order, groupIdx))
            }
        }
        orderedEntries.sort { $0.order < $1.order }

        for entry in orderedEntries {
            guard groups[entry.groupIdx].hasRemaining else { continue }
            let front = groups[entry.groupIdx].entries[groups[entry.groupIdx].cursor].occ
            if let cand = bin.bestPlacement(
                trimWidth: front.item.photoWidthMm, trimHeight: front.item.photoHeightMm,
                gap: gap, allowRotation: allowRotation, metric: .bestShortSideFit
            ) {
                let occ = groups[entry.groupIdx].popFront()
                bin.subtract(placed: cand.rect)
                boxes.append(PlacedBox(occ: occ, candidate: cand))
            }
        }
    }
}
