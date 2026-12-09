import Foundation
import PrintCraft2DEngine
import PrintCraftAI
import PrintCraftCore
import PrintCraftShop

extension StudioAppStore {
    func refreshCatalogs() async {
        do {
            services = try await repository.listServices(kind: nil)
            presets = try await repository.listPresets()
            templates = try await repository.listTemplates(category: nil, season: nil)
            printers = try await repository.listPrinters()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func refreshKanban() async {
        do {
            kanbanOrders = try await repository.fetchKanbanOrders(filter: kanbanFilter)
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func refreshCustomers(query: String) async {
        do {
            customers = try await repository.searchCustomers(query: query, limit: 200)
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func refreshModelCatalog() async {
        let currentCatalog = await modelDownloader.catalog()
        aiModels = currentCatalog
        try? await repository.syncInstalledAIModels(currentCatalog)
    }

    func updateOrderStatus(orderId: String, to status: OrderStatus) async {
        do {
            _ = try await repository.updateOrderStatus(orderId: orderId, to: status)
            await refreshKanban()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func recordFullPayment(orderId: String, totalAmountVnd: Int64) async {
        do {
            _ = try await repository.recordPayment(orderId: orderId, paidAmountVnd: totalAmountVnd)
            await refreshKanban()
            await refreshCustomers(query: "")
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func cloneOrderAndOpen(sourceOrderId: String) async {
        do {
            let cloned = try await repository.cloneOrder(sourceOrderId: sourceOrderId, newOrderName: nil)
            applyLoadedOrder(cloned)
            selectedDestination = .studio2D
            activeStep = .intake
            await refreshKanban()
            statusBanner = lang == .vietnamese
                ? "Đã nhân bản đơn \(cloned.order.orderCode) — sẵn sàng thả ảnh mới."
                : "Cloned order \(cloned.order.orderCode) — ready for photos."
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func createBatchCollectOrder() async {
        var collectedItems: [OrderPhotoItem] = []
        for status in [OrderStatus.new, OrderStatus.inProgress] {
            for summary in kanbanOrders[status] ?? [] where !summary.order.isInternalBatchRun {
                if let agg = try? await repository.fetchOrder(id: summary.order.id) {
                    for item in agg.items {
                        collectedItems.append(
                            cloneItemForBatch(item, originOrderId: agg.order.id, slotOrder: collectedItems.count)
                        )
                    }
                }
            }
        }
        let batchDraft = NewOrderDraft(
            orderCode: "BATCH-\(String(UUID().uuidString.prefix(5)).uppercased())",
            orderName: lang == .vietnamese ? "Gom đơn cuối ca" : "End-of-Shift Batch",
            layoutMode: .batch,
            isInternalBatchRun: true,
            items: collectedItems
        )
        do {
            let created = try await repository.createOrder(batchDraft)
            applyLoadedOrder(created)
            selectedDestination = .studio2D
            activeStep = .configure
            await refreshKanban()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    private func cloneItemForBatch(
        _ item: OrderPhotoItem,
        originOrderId: String,
        slotOrder: Int
    ) -> OrderPhotoItem {
        OrderPhotoItem(
            orderId: "",
            serviceItemId: item.serviceItemId,
            sourceOriginOrderId: originOrderId,
            sourcePathDisplay: item.sourcePathDisplay,
            bookmarkData: item.bookmarkData,
            archivedRelPath: item.archivedRelPath,
            sourceKind: item.sourceKind,
            pdfPageIndex: item.pdfPageIndex,
            pixelWidth: item.pixelWidth,
            pixelHeight: item.pixelHeight,
            photoWidthMm: item.photoWidthMm,
            photoHeightMm: item.photoHeightMm,
            quantity: item.quantity,
            cropX: item.cropX,
            cropY: item.cropY,
            cropZoom: item.cropZoom,
            brightness: item.brightness,
            contrast: item.contrast,
            temperature: item.temperature,
            colorPreset: item.colorPreset,
            borderStyle: item.borderStyle,
            cornerRadiusMm: item.cornerRadiusMm,
            enableBleed: item.enableBleed,
            frameStyleId: item.frameStyleId,
            isPolaroidMini: item.isPolaroidMini,
            isGiftBonusSlot: item.isGiftBonusSlot,
            aiEnhanced: item.aiEnhanced,
            aiEnhancementModel: item.aiEnhancementModel,
            enhancedCacheRelPath: item.enhancedCacheRelPath,
            slotOrder: slotOrder
        )
    }

    func markBatchOriginOrdersPrinted() async {
        guard let order = activeOrder?.order, order.isInternalBatchRun else { return }
        do {
            let updated = try await repository.markOriginOrdersPrinted(batchOrderId: order.id)
            await refreshKanban()
            statusBanner = lang == .vietnamese
                ? "Đã chuyển \(updated.count) đơn gốc sang Đã in."
                : "Marked \(updated.count) origin orders as Printed."
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func saveCustomer(_ customer: Customer) async {
        do {
            _ = try await repository.upsertCustomer(customer)
            await refreshCustomers(query: "")
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func saveService(_ service: ServiceItem) async {
        do {
            _ = try await repository.upsertService(service)
            await refreshCatalogs()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func savePreset(_ preset: PrintPreset) async {
        do {
            _ = try await repository.upsertPreset(preset)
            await refreshCatalogs()
            statusBanner = "\(t("config.saveCustomPreset")): \(preset.presetName)"
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func savePrinter(_ printer: PrinterConfiguration) async {
        do {
            _ = try await repository.upsertPrinter(printer)
            await refreshCatalogs()
            statusBanner = "\(t("printer.savePrinter")): \(printer.printerName)"
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func downloadAIModel(modelId: String) async {
        do {
            _ = try await modelDownloader.downloadModel(modelId: modelId) { progress in
                Task { @MainActor [weak self] in
                    self?.modelDownloadProgress[modelId] = progress
                }
            }
            modelDownloadProgress[modelId] = nil
            await refreshModelCatalog()
        } catch {
            modelDownloadProgress[modelId] = nil
            errorBanner = error.localizedDescription
            await refreshModelCatalog()
        }
    }

    func verifyAIModel(modelId: String) async {
        do {
            let valid = try await modelDownloader.verifyModelIntegrity(modelId: modelId)
            await refreshModelCatalog()
            statusBanner = valid ? t("hub.status.ready") : t("hub.status.corrupted")
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func deleteAIModel(modelId: String) async {
        do {
            try await modelDownloader.deleteModel(modelId: modelId)
            await refreshModelCatalog()
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func unloadIdleModels() async {
        await memoryArbiter.unloadAllIdleModels()
        await refreshResourceTelemetry()
    }

    func runDatabaseBackup() async -> URL? {
        do {
            let url = try await repository.performSafeSQLiteBackup(keepLastCount: 14)
            statusBanner = url.lastPathComponent
            return url
        } catch {
            errorBanner = error.localizedDescription
            return nil
        }
    }

    func runDeliveredPurge(olderThanDays: Int) async -> PurgeReport? {
        do {
            let report = try await repository.purgeDeliveredOrderArtifacts(olderThanDays: olderThanDays)
            statusBanner = "\(report.purgedOrderIds.count) orders • \(report.freedBytes / 1_024) KB"
            return report
        } catch {
            errorBanner = error.localizedDescription
            return nil
        }
    }
}
