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
        syncOrderLayoutSettings(presetId: .some(preset.id))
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
        if applyToAll {
            syncOrderLayoutSettings(templateId: .some(frameId))
        }
    }

    func applyColorToAllItems(_ adjustments: ColorAdjustmentValues) async {
        guard let aggregate = activeOrder else { return }
        let pendingLayoutTask = persistOrderSettingsTask
        let currentItemsTask = persistItemsTask
        currentItemsTask?.cancel()
        persistItemsTask = nil
        _ = await currentItemsTask?.value
        do {
            _ = try await repository.savePhotoItems(orderId: aggregate.order.id, items: aggregate.items)
            let updated = try await repository.applyColorAdjustmentsToAllItems(
                orderId: aggregate.order.id, adjustments: adjustments
            )
            let refreshed = try await repository.fetchOrder(id: aggregate.order.id)
            if let serverOrder = refreshed?.order {
                let mergedOrder = mergedOrderPreservingPendingLayout(serverOrder)
                activeOrder = PrintOrderAggregate(
                    order: mergedOrder,
                    customer: refreshed?.customer ?? aggregate.customer,
                    items: updated,
                    addons: refreshed?.addons ?? aggregate.addons,
                    metadata3D: refreshed?.metadata3D ?? aggregate.metadata3D
                )
            } else if pendingLayoutTask == nil {
                activeOrder = PrintOrderAggregate(
                    order: aggregate.order, customer: aggregate.customer,
                    items: updated, addons: aggregate.addons, metadata3D: aggregate.metadata3D
                )
            }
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

    func syncOrderLayoutSettings(
        templateId: String?? = nil,
        presetId: String?? = nil,
        targetPrinterId: String?? = nil,
        applyCalibrationToPdf: Bool? = nil,
        primaryServiceId: String?? = nil
    ) {
        guard let aggregate = activeOrder else {
            recomputeLayout()
            return
        }
        var order = aggregate.order
        order.paperSize = layoutConfig.paperSize
        order.customPaperWidthMm = layoutConfig.paperSize == .custom
            ? layoutConfig.customPaperDimensionsMm?.width
            : nil
        order.customPaperHeightMm = layoutConfig.paperSize == .custom
            ? layoutConfig.customPaperDimensionsMm?.height
            : nil
        order.layoutMode = layoutConfig.layoutMode
        order.gapBetweenPhotosMm = layoutConfig.gapBetweenPhotosMm
        order.marginTopMm = layoutConfig.marginMm.top
        order.marginBottomMm = layoutConfig.marginMm.bottom
        order.marginLeftMm = layoutConfig.marginMm.left
        order.marginRightMm = layoutConfig.marginMm.right
        order.bleedMarginMm = layoutConfig.bleedMarginMm
        order.hasCutLines = layoutConfig.hasCutLines
        order.cutLineStyle = layoutConfig.cutLineStyle
        order.cutLineThicknessPt = layoutConfig.cutLineThicknessPt
        order.cutLineContrastMode = layoutConfig.cutLineContrastMode
        order.manualCutOptimization = layoutConfig.manualCutOptimization
        order.showMarginCutLabels = layoutConfig.showMarginCutLabels
        if let templateId { order.templateId = templateId }
        if let presetId { order.presetId = presetId }
        if let targetPrinterId { order.targetPrinterId = targetPrinterId }
        if let applyCalibrationToPdf { order.applyPrinterCalibrationToPdf = applyCalibrationToPdf }
        if let primaryServiceId { order.primaryServiceId = primaryServiceId }

        activeOrder = PrintOrderAggregate(
            order: order, customer: aggregate.customer,
            items: aggregate.items, addons: aggregate.addons, metadata3D: aggregate.metadata3D
        )
        recomputeLayout()

        pendingOrderSave = order
        persistOrderSettingsGeneration &+= 1
        let generation = persistOrderSettingsGeneration
        let previousTask = persistOrderSettingsTask
        previousTask?.cancel()
        persistOrderSettingsTask = Task { [weak self] in
            _ = await previousTask?.value
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled, let self, let toSave = self.pendingOrderSave else { return }
            defer {
                if self.persistOrderSettingsGeneration == generation {
                    self.persistOrderSettingsTask = nil
                }
            }
            do {
                let updatedOrder = try await self.repository.updateOrder(toSave)
                if self.persistOrderSettingsGeneration == generation {
                    self.pendingOrderSave = nil
                }
                guard self.activeOrder?.order.id == updatedOrder.id,
                      let current = self.activeOrder else {
                    return
                }
                let finalOrder = self.mergedOrderPreservingPendingLayout(updatedOrder)
                self.activeOrder = PrintOrderAggregate(
                    order: finalOrder, customer: current.customer,
                    items: current.items, addons: current.addons, metadata3D: current.metadata3D
                )
            } catch {
                self.errorBanner = error.localizedDescription
            }
        }
    }

    func updateSelectedItemProperties(
        itemId: String,
        photoWidthMm: Double,
        photoHeightMm: Double,
        quantity: Int,
        serviceItemId: String?
    ) {
        guard let aggregate = activeOrder,
              let existing = aggregate.items.first(where: { $0.id == itemId }) else {
            return
        }
        let updatedItem = OrderPhotoItem(
            id: existing.id, orderId: existing.orderId, serviceItemId: serviceItemId,
            sourceOriginOrderId: existing.sourceOriginOrderId, sourcePathDisplay: existing.sourcePathDisplay,
            bookmarkData: existing.bookmarkData, archivedRelPath: existing.archivedRelPath,
            sourceKind: existing.sourceKind, pdfPageIndex: existing.pdfPageIndex,
            pixelWidth: existing.pixelWidth, pixelHeight: existing.pixelHeight,
            photoWidthMm: photoWidthMm, photoHeightMm: photoHeightMm, quantity: max(1, quantity),
            cropX: existing.cropX, cropY: existing.cropY, cropZoom: existing.cropZoom,
            brightness: existing.brightness, contrast: existing.contrast, temperature: existing.temperature,
            colorPreset: existing.colorPreset, borderStyle: existing.borderStyle,
            cornerRadiusMm: existing.cornerRadiusMm, enableBleed: existing.enableBleed,
            frameStyleId: existing.frameStyleId, isPolaroidMini: existing.isPolaroidMini,
            isGiftBonusSlot: existing.isGiftBonusSlot, aiEnhanced: existing.aiEnhanced,
            aiEnhancementModel: existing.aiEnhancementModel, enhancedCacheRelPath: existing.enhancedCacheRelPath,
            slotOrder: existing.slotOrder
        )
        updateSingleItem(updatedItem)
    }

    func setOrderAddon(service: ServiceItem, enabled: Bool, quantity: Int) async {
        guard let aggregate = activeOrder else { return }
        var addons = aggregate.addons.filter { $0.serviceItemId != service.id }
        if enabled {
            let safeQty = max(1, quantity)
            addons.append(OrderAddonItem(
                orderId: aggregate.order.id,
                serviceItemId: service.id,
                quantity: safeQty,
                appliedUnitPriceVnd: service.unitPriceVnd
            ))
        }
        do {
            let updated = try await repository.saveOrderAddons(orderId: aggregate.order.id, addons: addons)
            if activeOrder?.order.id == updated.order.id {
                let currentItems = activeOrder?.items ?? updated.items
                let mergedOrder = mergedOrderPreservingPendingLayout(updated.order)
                activeOrder = PrintOrderAggregate(
                    order: mergedOrder, customer: updated.customer,
                    items: currentItems, addons: updated.addons, metadata3D: updated.metadata3D
                )
            }
            await refreshKanban()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func persistItemsAsync(_ items: [OrderPhotoItem], orderId: String) {
        let previousTask = persistItemsTask
        previousTask?.cancel()
        persistItemsTask = Task { [weak self] in
            _ = await previousTask?.value
            try? await Task.sleep(for: .milliseconds(100))
            guard !Task.isCancelled, let self else { return }
            let latestItems = self.activeOrder?.order.id == orderId
                ? (self.activeOrder?.items ?? items)
                : items
            await self.persistItemsNow(latestItems, orderId: orderId, replaceInMemoryItems: false)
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
            let mergedOrder = mergedOrderPreservingPendingLayout(saved.order)
            activeOrder = PrintOrderAggregate(
                order: mergedOrder,
                customer: saved.customer,
                items: mergedItems,
                addons: saved.addons,
                metadata3D: saved.metadata3D
            )
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    private func mergedOrderPreservingPendingLayout(_ serverOrder: PrintOrder) -> PrintOrder {
        guard var localPending = pendingOrderSave, localPending.id == serverOrder.id else {
            return serverOrder
        }
        localPending.totalAmountVnd = serverOrder.totalAmountVnd
        localPending.paidAmountVnd = serverOrder.paidAmountVnd
        localPending.unpaidAmountVnd = serverOrder.unpaidAmountVnd
        localPending.paymentStatus = serverOrder.paymentStatus
        localPending.status = serverOrder.status
        localPending.purgedAt = serverOrder.purgedAt
        localPending.updatedAt = serverOrder.updatedAt
        pendingOrderSave = localPending
        return localPending
    }
}
