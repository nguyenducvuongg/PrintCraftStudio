import AppKit
import Foundation
import PrintCraft2DEngine
import PrintCraftAI
import PrintCraftCore
import PrintCraftShop

extension StudioAppStore {
    func startDraftOrder(
        orderName: String? = nil,
        customerId: String? = nil,
        serviceId: String? = nil,
        preset: PrintPreset? = nil,
        storageMode: StorageMode = .bookmarkReference
    ) async {
        let resolvedService = serviceId ?? services.first(where: { !$0.isAddon })?.id
        let svc = services.first(where: { $0.id == resolvedService })
        if let preset {
            defaultPhotoWidthMm = preset.photoWidthMm
            defaultPhotoHeightMm = preset.photoHeightMm
        } else if let svc {
            defaultPhotoWidthMm = svc.defaultPhotoWidthMm
            defaultPhotoHeightMm = svc.defaultPhotoHeightMm
        }
        let code = "ORD-\(String(UUID().uuidString.prefix(6)).uppercased())"
        let title = orderName ?? (lang == .vietnamese ? "Đơn in mới" : "New Print Order")
        let draft = buildOrderDraft(
            code: code, title: title, customerId: customerId,
            serviceId: resolvedService, preset: preset, svc: svc, storageMode: storageMode
        )
        do {
            let aggregate = try await repository.createOrder(draft)
            applyLoadedOrder(aggregate)
            await refreshKanban()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func openOrder(id orderId: String) async {
        do {
            guard let aggregate = try await repository.fetchOrder(id: orderId) else { return }
            applyLoadedOrder(aggregate)
            selectedDestination = .studio2D
            activeStep = aggregate.items.isEmpty ? .intake : .configure
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func applyLoadedOrder(_ aggregate: PrintOrderAggregate) {
        activeOrder = aggregate
        layoutConfig = LayoutSheetConfiguration(
            order: aggregate.order,
            allowRotation: layoutConfig.allowRotation,
            suggestEmptySlotGifts: layoutConfig.suggestEmptySlotGifts
        )
        if let first = aggregate.items.first {
            defaultPhotoWidthMm = first.photoWidthMm
            defaultPhotoHeightMm = first.photoHeightMm
            selectedItemId = first.id
        } else {
            if let preset = presets.first(where: { $0.id == aggregate.order.presetId }) {
                defaultPhotoWidthMm = preset.photoWidthMm
                defaultPhotoHeightMm = preset.photoHeightMm
            } else if let svc = services.first(where: { $0.id == aggregate.order.primaryServiceId }) {
                defaultPhotoWidthMm = svc.defaultPhotoWidthMm
                defaultPhotoHeightMm = svc.defaultPhotoHeightMm
            }
            selectedItemId = nil
        }
        resolveSourceURLsAndThumbnails(for: aggregate.items)
        recomputeLayout()
    }

    func ingestURLs(_ urls: [URL]) async {
        guard !urls.isEmpty else { return }
        if activeOrder == nil {
            await startDraftOrder()
        }
        guard let order = activeOrder?.order else { return }
        let service = OrderIntakeService(storagePaths: storagePaths)
        do {
            let startSlot = (activeOrder?.items.map(\.slotOrder).max() ?? -1) + 1
            let batch = try service.ingest(
                urls: urls,
                orderId: order.id,
                storageMode: order.storageMode,
                defaultPhotoSizeMm: SizeMm(width: defaultPhotoWidthMm, height: defaultPhotoHeightMm),
                startingSlotOrder: startSlot
            )
            skippedIntakeFiles = batch.skippedFiles
            for (itemId, thumbURL) in batch.thumbnailURLsByItemId {
                thumbnailURLsByItemId[itemId] = thumbURL
            }
            let tagged = batch.acceptedItems.map { item -> OrderPhotoItem in
                var copy = item
                copy.serviceItemId = order.primaryServiceId
                return copy
            }
            if !tagged.isEmpty {
                let updated = try await repository.addPhotoItems(orderId: order.id, items: tagged)
                applyLoadedOrder(updated)
                activeStep = .configure
                await refreshKanban()
            }
            if !batch.skippedFiles.isEmpty {
                statusBanner = "\(t("intake.skippedCount")): \(batch.skippedFiles.count)"
            }
        } catch {
            errorBanner = error.localizedDescription
        }
        await refreshResourceTelemetry()
    }

    func relinkMissingFolder(_ folderURL: URL) {
        guard var order = activeOrder else { return }
        var updatedItems = order.items
        var relinkedItems: [OrderPhotoItem] = []
        for idx in updatedItems.indices where missingSourceItemIds.contains(updatedItems[idx].id) {
            let display = updatedItems[idx].sourcePathDisplay
            let rawName = updatedItems[idx].sourceKind == .pdfPage
                ? display.replacingOccurrences(of: #"#p\d+$"#, with: "", options: .regularExpression)
                : display
            guard !rawName.isEmpty,
                  let candidate = try? IDValidator.safeChildURL(parent: folderURL, childName: rawName),
                  FileManager.default.fileExists(atPath: candidate.path),
                  let bookmark = try? SecurityScopedBookmarkService.createBookmark(for: candidate) else {
                continue
            }
            updatedItems[idx].bookmarkData = bookmark
            resolvedSourceURLs[updatedItems[idx].id] = candidate
            missingSourceItemIds.remove(updatedItems[idx].id)
            relinkedItems.append(updatedItems[idx])
        }
        order = PrintOrderAggregate(
            order: order.order, customer: order.customer,
            items: updatedItems, addons: order.addons, metadata3D: order.metadata3D
        )
        activeOrder = order
        if !relinkedItems.isEmpty {
            persistItemsAsync(relinkedItems, orderId: order.order.id)
            statusBanner = lang == .vietnamese
                ? "Đã liên kết lại \(relinkedItems.count) tệp ảnh gốc."
                : "Relinked \(relinkedItems.count) original files."
        }
    }

    func recomputeLayout() {
        guard let aggregate = activeOrder else {
            layoutResult = StudioAppStore.emptyLayoutResult()
            return
        }
        do {
            let result = try solveCurrentLayout(items: aggregate.items, config: layoutConfig)
            layoutResult = result
            if selectedSheetIndex >= result.totalSheetCount {
                selectedSheetIndex = max(0, result.totalSheetCount - 1)
            }
            errorBanner = nil
        } catch {
            layoutResult = StudioAppStore.emptyLayoutResult()
            errorBanner = error.localizedDescription
        }
    }

    func swapPhotoSlots(sourceItemId: String, targetItemId: String) async {
        guard var aggregate = activeOrder, sourceItemId != targetItemId else { return }
        var orderedIds = aggregate.items.sorted(by: { $0.slotOrder < $1.slotOrder }).map(\.id)
        guard let srcIdx = orderedIds.firstIndex(of: sourceItemId),
              let dstIdx = orderedIds.firstIndex(of: targetItemId) else { return }
        orderedIds.swapAt(srcIdx, dstIdx)
        do {
            let updatedItems = try await repository.reorderPhotoSlots(
                orderId: aggregate.order.id, orderedItemIds: orderedIds
            )
            aggregate = PrintOrderAggregate(
                order: aggregate.order, customer: aggregate.customer,
                items: updatedItems, addons: aggregate.addons, metadata3D: aggregate.metadata3D
            )
            activeOrder = aggregate
            recomputeLayout()
        } catch {
            errorBanner = error.localizedDescription
        }
    }
}

private extension StudioAppStore {
    func buildOrderDraft(
        code: String,
        title: String,
        customerId: String?,
        serviceId: String?,
        preset: PrintPreset?,
        svc: ServiceItem?,
        storageMode: StorageMode
    ) -> NewOrderDraft {
        NewOrderDraft(
            orderCode: code,
            orderName: title,
            orderKind: .photo2D,
            customerId: customerId,
            paperSize: preset?.paperSize ?? svc?.defaultPaperSize ?? .a4,
            customPaperWidthMm: preset?.customPaperWidthMm,
            customPaperHeightMm: preset?.customPaperHeightMm,
            layoutMode: .grid,
            gapBetweenPhotosMm: preset?.gapBetweenPhotosMm ?? 3.0,
            marginTopMm: preset?.marginTopMm ?? 5.0,
            marginBottomMm: preset?.marginBottomMm ?? 5.0,
            marginLeftMm: preset?.marginLeftMm ?? 5.0,
            marginRightMm: preset?.marginRightMm ?? 5.0,
            bleedMarginMm: preset?.bleedMarginMm ?? 1.5,
            hasCutLines: preset?.hasCutLines ?? true,
            cutLineStyle: preset?.cutLineStyle ?? .marginTicks,
            cutLineThicknessPt: preset?.cutLineThicknessPt ?? 0.35,
            cutLineContrastMode: preset?.cutLineContrastMode ?? .highContrastDualTone,
            manualCutOptimization: preset?.manualCutOptimization ?? true,
            showMarginCutLabels: preset?.showMarginCutLabels ?? true,
            primaryServiceId: serviceId,
            presetId: preset?.id,
            storageMode: storageMode
        )
    }

    func solveCurrentLayout(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult {
        switch config.layoutMode {
        case .grid:
            return try GridSolver().solve(items: items, config: config)
        case .repeat:
            return try RepeatSolver().solve(items: items, config: config)
        case .single:
            return try SingleSolver().solve(items: items, config: config)
        case .multiSize:
            return try MultiSizeMaxRectsSolver().solve(items: items, config: config)
        case .collage:
            return try SpecializedTemplateSolver.solvePhotoboothStrip(
                items: items, paperSize: config.paperSize, cutLineStyle: config.cutLineStyle
            )
        case .batch:
            return try BatchCollector().solve(items: items, config: config)
        }
    }

    func resolveSourceURLsAndThumbnails(for items: [OrderPhotoItem]) {
        resolvedSourceURLs.removeAll()
        thumbnailURLsByItemId.removeAll()
        missingSourceItemIds.removeAll()
        for item in items {
            if let thumbURL = existingThumbnailURL(forItemId: item.id) {
                thumbnailURLsByItemId[item.id] = thumbURL
            }
            if let rel = item.archivedRelPath,
               let candidate = safeArchiveURL(relativePath: rel),
               FileManager.default.fileExists(atPath: candidate.path) {
                resolvedSourceURLs[item.id] = candidate
                continue
            }
            if let bookmark = item.bookmarkData {
                if let resolved = try? SecurityScopedBookmarkService.resolveBookmark(bookmark) {
                    resolvedSourceURLs[item.id] = resolved.url
                } else {
                    missingSourceItemIds.insert(item.id)
                }
            }
        }
    }

    private func existingThumbnailURL(forItemId itemId: String) -> URL? {
        for ext in ["heic", "jpg"] {
            if let candidate = try? IDValidator.safeChildURL(
                parent: storagePaths.thumbnailsCacheDir,
                childName: "\(itemId).\(ext)"
            ), FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return nil
    }

    private func safeArchiveURL(relativePath: String) -> URL? {
        let base = storagePaths.orders2DDir.standardizedFileURL
        let candidate = base.appendingPathComponent(relativePath).standardizedFileURL
        let prefix = base.path.hasSuffix("/") ? base.path : base.path + "/"
        return candidate.path.hasPrefix(prefix) ? candidate : nil
    }
}
