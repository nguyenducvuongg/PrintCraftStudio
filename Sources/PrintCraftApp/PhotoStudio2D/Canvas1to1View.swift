import AppKit
import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import SwiftUI

struct Canvas1to1View: View {
    @Bindable var store: StudioAppStore
    @State private var draggedItemId: String?
    @State private var blurryPopoverItem: OrderPhotoItem?

    var body: some View {
        VStack(spacing: 0) {
            canvasToolbar
            Divider()
            GeometryReader { proxy in
                ScrollView([.horizontal, .vertical]) {
                    sheetStage(viewportSize: proxy.size)
                        .frame(minWidth: proxy.size.width, minHeight: proxy.size.height)
                        .padding(24)
                }
                .background(Color(nsColor: .underPageBackgroundColor))
            }
        }
        .popover(item: $blurryPopoverItem) { item in
            blurryWarningPopover(for: item)
        }
    }

    private var canvasToolbar: some View {
        HStack(spacing: 10) {
            Toggle(store.t("canvas.zoom1to1"), isOn: $store.usePhysical1to1Zoom)
                .toggleStyle(.button)

            if !store.usePhysical1to1Zoom {
                Slider(value: $store.zoomMultiplier, in: 0.5...2.5, step: 0.1)
                    .frame(width: 110)
                Text("\(Int((store.zoomMultiplier * 100).rounded()))%")
                    .font(.caption.monospacedDigit())
            }

            Toggle(store.t("canvas.softProofToggle"), isOn: $store.softProofEnabled)
                .toggleStyle(.switch)
                .controlSize(.small)

            Spacer()

            if store.layoutResult.totalSheetCount > 0 {
                sheetPaginator
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(.bar)
    }

    private var sheetPaginator: some View {
        HStack(spacing: 6) {
            Button {
                store.selectedSheetIndex = max(0, store.selectedSheetIndex - 1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(store.selectedSheetIndex <= 0)

            Text("\(store.t("canvas.sheetOf")) \(store.selectedSheetIndex + 1) / \(store.layoutResult.totalSheetCount)")
                .font(.caption.monospacedDigit().bold())

            Button {
                store.selectedSheetIndex = min(store.layoutResult.totalSheetCount - 1, store.selectedSheetIndex + 1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(store.selectedSheetIndex >= store.layoutResult.totalSheetCount - 1)
        }
    }

    @ViewBuilder
    private func sheetStage(viewportSize: CGSize) -> some View {
        if let sheet = activeSheet {
            let pointsPerMm = resolvedPointsPerMm(for: sheet.paperDimensionsMm, viewportSize: viewportSize)
            let sheetW = sheet.paperDimensionsMm.width * pointsPerMm
            let sheetH = sheet.paperDimensionsMm.height * pointsPerMm
            let cutSegments = activeCutSegments

            ZStack(alignment: .topLeading) {
                // Strict #FFFFFF physical paper background across Light & Dark modes per CanvasSurfacePolicy.
                Rectangle()
                    .fill(paperSurfaceColor)
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 4)

                safePrintableGuide(paper: sheet.paperDimensionsMm, pointsPerMm: pointsPerMm)

                ForEach(sheet.slots) { slot in
                    slotView(slot: slot, pointsPerMm: pointsPerMm)
                }

                cutLinesOverlay(segments: cutSegments, pointsPerMm: pointsPerMm)
            }
            .frame(width: sheetW, height: sheetH)
        }
    }

    private var paperSurfaceColor: Color {
        let hex = CanvasSurfacePolicy.sheetPaperHexColor(for: store.preferences.appearanceMode)
        return hex == "#FFFFFF" ? Color(red: 1.0, green: 1.0, blue: 1.0) : .white
    }

    private func safePrintableGuide(paper: SizeMm, pointsPerMm: Double) -> some View {
        let margin = store.layoutConfig.marginMm
        let rect = CGRect(
            x: margin.left * pointsPerMm,
            y: margin.top * pointsPerMm,
            width: max(0, paper.width - margin.horizontalTotal) * pointsPerMm,
            height: max(0, paper.height - margin.verticalTotal) * pointsPerMm
        )
        return Rectangle()
            .stroke(Color.blue.opacity(0.25), style: StrokeStyle(lineWidth: 0.75, dash: [4, 4]))
            .frame(width: rect.width, height: rect.height)
            .offset(x: rect.minX, y: rect.minY)
    }

    private func slotView(slot: PlacedPhotoSlot, pointsPerMm: Double) -> some View {
        let item = store.activeOrder?.items.first(where: { $0.id == slot.orderItemId })
        let framePt = CGRect(
            x: slot.frameMm.minX * pointsPerMm,
            y: slot.frameMm.minY * pointsPerMm,
            width: slot.frameMm.width * pointsPerMm,
            height: slot.frameMm.height * pointsPerMm
        )
        let cornerPt = CGFloat(slot.cornerRadiusMm * pointsPerMm)
        let isSelected = store.selectedSlotId == slot.id

        return SlotCanvasTile(
            store: store,
            slot: slot,
            item: item,
            frameSizePt: framePt.size,
            cornerPt: cornerPt,
            pointsPerMm: pointsPerMm,
            isSelected: isSelected,
            onTapBlurry: {
                blurryPopoverItem = item
            }
        )
        .frame(width: framePt.width, height: framePt.height)
        .offset(x: framePt.minX, y: framePt.minY)
        .onTapGesture(count: 2) {
            store.selectedSlotId = slot.id
            store.selectedItemId = slot.orderItemId
            store.cropEditItemId = slot.orderItemId
        }
        .onTapGesture(count: 1) {
            store.selectedSlotId = slot.id
            store.selectedItemId = slot.orderItemId
        }
        .onDrag {
            draggedItemId = slot.orderItemId
            return NSItemProvider(object: slot.orderItemId as NSString)
        }
        .onDrop(of: [.plainText], isTargeted: nil) { _ in
            guard let sourceId = draggedItemId else { return false }
            draggedItemId = nil
            Task { await store.swapPhotoSlots(sourceItemId: sourceId, targetItemId: slot.orderItemId) }
            return true
        }
    }

    private func cutLinesOverlay(segments: [CutMarkSegmentMm], pointsPerMm: Double) -> some View {
        Canvas { context, _ in
            guard store.layoutConfig.hasCutLines else { return }
            let thickness = CGFloat(store.layoutConfig.cutLineThicknessPt)
            var path = Path()
            for seg in segments {
                path.move(to: CGPoint(x: seg.startMm.xMm * pointsPerMm, y: seg.startMm.yMm * pointsPerMm))
                path.addLine(to: CGPoint(x: seg.endMm.xMm * pointsPerMm, y: seg.endMm.yMm * pointsPerMm))
            }
            if store.layoutConfig.cutLineContrastMode == .highContrastDualTone {
                context.stroke(path, with: .color(.white.opacity(0.9)), lineWidth: thickness + 1.2)
            }
            context.stroke(path, with: .color(Color(white: 0.12)), lineWidth: thickness)
        }
        .allowsHitTesting(false)
    }

    private func blurryWarningPopover(for item: OrderPhotoItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(store.t("intake.blurryWarning"), systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.orange)
            Text(String(format: "%.0f DPI", item.calculatedDpi))
                .font(.title3.monospacedDigit().bold())

            Button(store.t("intake.blurryActionShrink")) {
                let rec = DpiAnalyzer.compute(for: item).recommendedMaxPrintSizeMm
                let w = max(10.0, rec.width.rounded(.down))
                let h = max(10.0, rec.height.rounded(.down))
                store.updateAllItemsDimensionsAndBorder(widthMm: w, heightMm: h)
                blurryPopoverItem = nil
            }
            Button(store.t("intake.blurryActionAI")) {
                blurryPopoverItem = nil
                store.upscaleItemId = item.id
            }
            .buttonStyle(.borderedProminent)
            Button(store.t("intake.blurryActionResend")) {
                store.statusBanner = "\(item.sourcePathDisplay): \(store.t("intake.blurryActionResend"))"
                blurryPopoverItem = nil
            }
        }
        .padding(14)
        .frame(width: 260)
    }

    private var activeSheet: LayoutSheet? {
        let sheets = store.layoutResult.sheets
        guard sheets.indices.contains(store.selectedSheetIndex) else { return nil }
        return sheets[store.selectedSheetIndex]
    }

    private var activeCutSegments: [CutMarkSegmentMm] {
        let list = store.layoutResult.cutMarksPerSheet
        guard list.indices.contains(store.selectedSheetIndex) else { return [] }
        return list[store.selectedSheetIndex]
    }

    private func resolvedPointsPerMm(for paper: SizeMm, viewportSize: CGSize) -> Double {
        if store.usePhysical1to1Zoom {
            return physicalScreenPointsPerMm()
        }
        let availW = max(120.0, viewportSize.width - 72.0)
        let availH = max(120.0, viewportSize.height - 72.0)
        let fitScale = min(availW / max(1.0, paper.width), availH / max(1.0, paper.height))
        return fitScale * store.zoomMultiplier
    }

    private func physicalScreenPointsPerMm() -> Double {
        if let screen = NSScreen.main,
           let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID {
            let mmSize = CGDisplayScreenSize(screenNumber)
            if mmSize.width > 10.0, screen.frame.width > 10.0 {
                return Double(screen.frame.width / mmSize.width)
            }
        }
        return UnitConverter.pointsPerMm
    }
}

private struct SlotCanvasTile: View {
    let store: StudioAppStore
    let slot: PlacedPhotoSlot
    let item: OrderPhotoItem?
    let frameSizePt: CGSize
    let cornerPt: CGFloat
    let pointsPerMm: Double
    let isSelected: Bool
    let onTapBlurry: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: cornerPt)
                .fill(Color.white)

            contentLayer
                .clipShape(RoundedRectangle(cornerRadius: cornerPt))

            if let frameId = slot.frameStyleId,
               let frameImg = SeasonalFrameBundle.overlayCGImage(forFrameId: frameId) {
                let preRotW = slot.isRotated90 ? frameSizePt.height : frameSizePt.width
                let preRotH = slot.isRotated90 ? frameSizePt.width : frameSizePt.height
                Image(nsImage: NSImage(cgImage: frameImg, size: CGSize(width: preRotW, height: preRotH)))
                    .resizable()
                    .frame(width: preRotW, height: preRotH)
                    .rotationEffect(.degrees(slot.isRotated90 ? -90 : 0))
                    .frame(width: frameSizePt.width, height: frameSizePt.height)
                    .clipShape(RoundedRectangle(cornerRadius: cornerPt))
            }

            badgeOverlay
        }
        .overlay(
            RoundedRectangle(cornerRadius: cornerPt)
                .stroke(isSelected ? Color.accentColor : Color.gray.opacity(0.35), lineWidth: isSelected ? 2 : 0.6)
        )
    }

    @ViewBuilder
    private var contentLayer: some View {
        let insetRect = SpecializedTemplateSolver.insetContentRect(
            for: slot.frameMm, borderStyle: slot.borderStyle, isRotated90: slot.isRotated90
        )
        let insetLeft = (insetRect.minX - slot.frameMm.minX) * pointsPerMm
        let insetTop = (insetRect.minY - slot.frameMm.minY) * pointsPerMm
        let insetW = max(1, insetRect.width * pointsPerMm)
        let insetH = max(1, insetRect.height * pointsPerMm)
        let preRotW = slot.isRotated90 ? insetH : insetW
        let preRotH = slot.isRotated90 ? insetW : insetH

        if let nsImage = loadDisplayImage() {
            Image(nsImage: nsImage)
                .resizable()
                .scaledToFill()
                .frame(width: preRotW, height: preRotH)
                .clipped()
                .rotationEffect(.degrees(slot.isRotated90 ? -90 : 0))
                .frame(width: insetW, height: insetH)
                .clipped()
                .offset(x: insetLeft, y: insetTop)
                .frame(width: frameSizePt.width, height: frameSizePt.height, alignment: .topLeading)
        } else {
            Color(white: 0.94)
                .frame(width: insetW, height: insetH)
                .offset(x: insetLeft, y: insetTop)
                .frame(width: frameSizePt.width, height: frameSizePt.height, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private var badgeOverlay: some View {
        VStack(alignment: .trailing, spacing: 3) {
            if let item, item.isBlurryWarning {
                Button(action: onTapBlurry) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.white)
                        .padding(3)
                        .background(Color.orange, in: Circle())
                }
                .buttonStyle(.plain)
            }
            if let item, item.sourceKind == .pdfPage {
                Text("PDF")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Color.blue.opacity(0.85), in: Capsule())
            }
            if let origin = slot.originOrderId {
                Text(String(origin.prefix(10)))
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Color.purple.opacity(0.85), in: Capsule())
            }
        }
        .padding(4)
    }

    private func loadDisplayImage() -> NSImage? {
        if let item,
           let sourceURL = store.resolvedSourceURLs[item.id],
           store.softProofEnabled || itemHasPreviewableEdits(item) {
            let targetW = slot.isRotated90 ? frameSizePt.height : frameSizePt.width
            let targetH = slot.isRotated90 ? frameSizePt.width : frameSizePt.height
            if let rendered = try? store.imagePipeline.renderPreviewCGImage(
                item: item,
                sourceURL: sourceURL,
                targetPixelSize: CGSize(width: max(60, targetW * 2), height: max(60, targetH * 2)),
                softProofIccURL: store.softProofEnabled ? activePrinterIccURL() : nil
            ) {
                return NSImage(cgImage: rendered, size: CGSize(width: targetW, height: targetH))
            }
        }
        if let thumbURL = store.thumbnailURLsByItemId[slot.orderItemId],
           let img = NSImage(contentsOf: thumbURL) {
            return img
        }
        if let sourceURL = store.resolvedSourceURLs[slot.orderItemId] {
            return NSImage(contentsOf: sourceURL)
        }
        return nil
    }

    private func itemHasPreviewableEdits(_ item: OrderPhotoItem) -> Bool {
        abs(item.brightness) > 1e-6 ||
            abs(item.contrast) > 1e-6 ||
            abs(item.temperature) > 1e-6 ||
            item.colorPreset != .none ||
            abs(item.cropZoom - 1.0) > 1e-6 ||
            abs(item.cropX - 0.5) > 1e-6 ||
            abs(item.cropY - 0.5) > 1e-6
    }

    private func activePrinterIccURL() -> URL? {
        guard let order = store.activeOrder?.order else { return nil }
        let printer = store.printers.first(where: { $0.id == order.targetPrinterId }) ?? store.printers.first
        guard let rel = printer?.iccProfileRelPath else { return nil }
        let candidate = store.storagePaths.profilesDir
            .appendingPathComponent("icc", isDirectory: true)
            .appendingPathComponent(rel)
        return FileManager.default.fileExists(atPath: candidate.path) ? candidate : nil
    }
}
