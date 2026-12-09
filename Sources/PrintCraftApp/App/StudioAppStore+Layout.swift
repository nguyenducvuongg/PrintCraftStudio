import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import PrintCraftShop

extension StudioAppStore {
    func applyPreset(_ preset: PrintPreset) {
        defaultPhotoWidthMm = preset.photoWidthMm
        defaultPhotoHeightMm = preset.photoHeightMm
        layoutConfig.paperSize = preset.paperSize
        if let customW = preset.customPaperWidthMm, let customH = preset.customPaperHeightMm {
            layoutConfig.customPaperDimensionsMm = SizeMm(width: customW, height: customH)
        }
        layoutConfig.marginMm = EdgeInsetsMm(
            top: preset.marginTopMm, left: preset.marginLeftMm,
            bottom: preset.marginBottomMm, right: preset.marginRightMm
        )
        layoutConfig.gapBetweenPhotosMm = preset.gapBetweenPhotosMm
        layoutConfig.bleedMarginMm = preset.bleedMarginMm
        layoutConfig.hasCutLines = preset.hasCutLines
        layoutConfig.cutLineStyle = preset.cutLineStyle
        layoutConfig.cutLineThicknessPt = preset.cutLineThicknessPt
        layoutConfig.cutLineContrastMode = preset.cutLineContrastMode
        layoutConfig.manualCutOptimization = preset.manualCutOptimization
        layoutConfig.showMarginCutLabels = preset.showMarginCutLabels
        updateAllItemsDimensionsAndBorder(
            widthMm: preset.photoWidthMm, heightMm: preset.photoHeightMm,
            border: preset.borderType, cornerRadiusMm: preset.cornerRadiusMm
        )
    }

    func updateAllItemsDimensionsAndBorder(
        widthMm: Double,
        heightMm: Double,
        border: BorderStyle? = nil,
        cornerRadiusMm: Double? = nil,
        isPolaroidMini: Bool? = nil
    ) {
        defaultPhotoWidthMm = widthMm
        defaultPhotoHeightMm = heightMm
        guard let aggregate = activeOrder else {
            recomputeLayout()
            return
        }
        let updated = aggregate.items.map { item -> OrderPhotoItem in
            var copy = OrderPhotoItem(
                id: item.id, orderId: item.orderId, serviceItemId: item.serviceItemId,
                sourceOriginOrderId: item.sourceOriginOrderId, sourcePathDisplay: item.sourcePathDisplay,
                bookmarkData: item.bookmarkData, archivedRelPath: item.archivedRelPath,
                sourceKind: item.sourceKind, pdfPageIndex: item.pdfPageIndex,
                pixelWidth: item.pixelWidth, pixelHeight: item.pixelHeight,
                photoWidthMm: widthMm, photoHeightMm: heightMm, quantity: item.quantity,
                cropX: item.cropX, cropY: item.cropY, cropZoom: item.cropZoom,
                brightness: item.brightness, contrast: item.contrast, temperature: item.temperature,
                colorPreset: item.colorPreset, borderStyle: border ?? item.borderStyle,
                cornerRadiusMm: cornerRadiusMm ?? item.cornerRadiusMm, enableBleed: item.enableBleed,
                frameStyleId: item.frameStyleId, isPolaroidMini: isPolaroidMini ?? item.isPolaroidMini,
                isGiftBonusSlot: item.isGiftBonusSlot, aiEnhanced: item.aiEnhanced,
                aiEnhancementModel: item.aiEnhancementModel, enhancedCacheRelPath: item.enhancedCacheRelPath,
                slotOrder: item.slotOrder
            )
            copy.slotOrder = item.slotOrder
            return copy
        }
        activeOrder = PrintOrderAggregate(
            order: aggregate.order, customer: aggregate.customer,
            items: updated, addons: aggregate.addons, metadata3D: aggregate.metadata3D
        )
        recomputeLayout()
        persistItemsAsync(updated, orderId: aggregate.order.id)
    }

    func applySeasonalFrame(_ frameId: String?, applyToAll: Bool) {
        guard let aggregate = activeOrder else { return }
        let targetIds = applyToAll
            ? Set(aggregate.items.map(\.id))
            : Set([selectedItemId].compactMap { $0 })
        guard !targetIds.isEmpty else { return }
        let meta = frameId.flatMap { SeasonalFrameBundle.metadata(forFrameId: $0) }
        let updated = aggregate.items.map { item -> OrderPhotoItem in
            guard targetIds.contains(item.id) else { return item }
            var copy = item
            copy.frameStyleId = frameId
            if let meta {
                copy.borderStyle = meta.defaultBorderStyle
                copy.cornerRadiusMm = meta.defaultCornerRadiusMm
            }
            return copy
        }
        activeOrder = PrintOrderAggregate(
            order: aggregate.order, customer: aggregate.customer,
            items: updated, addons: aggregate.addons, metadata3D: aggregate.metadata3D
        )
        recomputeLayout()
        persistItemsAsync(updated, orderId: aggregate.order.id)
    }

    func applyColorToAllItems(_ adjustments: ColorAdjustmentValues) async {
        guard let aggregate = activeOrder else { return }
        do {
            _ = try await repository.savePhotoItems(orderId: aggregate.order.id, items: aggregate.items)
            let updated = try await repository.applyColorAdjustmentsToAllItems(
                orderId: aggregate.order.id, adjustments: adjustments
            )
            let refreshed = try await repository.fetchOrder(id: aggregate.order.id)
            activeOrder = PrintOrderAggregate(
                order: refreshed?.order ?? aggregate.order,
                customer: refreshed?.customer ?? aggregate.customer,
                items: updated,
                addons: refreshed?.addons ?? aggregate.addons,
                metadata3D: refreshed?.metadata3D ?? aggregate.metadata3D
            )
            recomputeLayout()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func updateSingleItem(_ updatedItem: OrderPhotoItem) {
        guard let aggregate = activeOrder else { return }
        let updated = aggregate.items.map { $0.id == updatedItem.id ? updatedItem : $0 }
        activeOrder = PrintOrderAggregate(
            order: aggregate.order, customer: aggregate.customer,
            items: updated, addons: aggregate.addons, metadata3D: aggregate.metadata3D
        )
        recomputeLayout()
        persistItemsAsync([updatedItem], orderId: aggregate.order.id)
    }

    func insertComplimentaryGiftSlot(_ suggestion: EmptySlotSuggestion) async {
        guard let aggregate = activeOrder, let hero = aggregate.items.first else { return }
        let giftFrameId = suggestion.suggestedTemplateId ?? "tpl_xmas_snow_ice"
        let giftItem = OrderPhotoItem(
            orderId: aggregate.order.id,
            serviceItemId: hero.serviceItemId,
            sourcePathDisplay: hero.sourcePathDisplay,
            bookmarkData: hero.bookmarkData,
            archivedRelPath: hero.archivedRelPath,
            sourceKind: hero.sourceKind,
            pdfPageIndex: hero.pdfPageIndex,
            pixelWidth: hero.pixelWidth,
            pixelHeight: hero.pixelHeight,
            photoWidthMm: suggestion.candidateFrameMm.width,
            photoHeightMm: suggestion.candidateFrameMm.height,
            quantity: 1,
            borderStyle: .thin,
            frameStyleId: giftFrameId,
            isGiftBonusSlot: true,
            slotOrder: (aggregate.items.map(\.slotOrder).max() ?? 0) + 1
        )
        if let src = resolvedSourceURLs[hero.id] {
            resolvedSourceURLs[giftItem.id] = src
        }
        if let thumb = thumbnailURLsByItemId[hero.id] {
            thumbnailURLsByItemId[giftItem.id] = thumb
        }
        var items = aggregate.items
        items.append(giftItem)
        activeOrder = PrintOrderAggregate(
            order: aggregate.order, customer: aggregate.customer,
            items: items, addons: aggregate.addons, metadata3D: aggregate.metadata3D
        )
        recomputeLayout()
        await persistItemsNow(items, orderId: aggregate.order.id, replaceInMemoryItems: true)
    }

    private func persistItemsAsync(_ items: [OrderPhotoItem], orderId: String) {
        Task { [weak self] in
            await self?.persistItemsNow(items, orderId: orderId, replaceInMemoryItems: false)
        }
    }

    private func persistItemsNow(
        _ items: [OrderPhotoItem],
        orderId: String,
        replaceInMemoryItems: Bool
    ) async {
        do {
            let saved = try await repository.savePhotoItems(orderId: orderId, items: items)
            guard activeOrder?.order.id == saved.order.id else { return }
            let mergedItems = replaceInMemoryItems ? saved.items : (activeOrder?.items ?? saved.items)
            activeOrder = PrintOrderAggregate(
                order: saved.order,
                customer: saved.customer,
                items: mergedItems,
                addons: saved.addons,
                metadata3D: saved.metadata3D
            )
        } catch {
            errorBanner = error.localizedDescription
        }
    }
}
