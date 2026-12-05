import Foundation
import PrintCraftCore

/// Single billed service or addon line in an order pricing breakdown.
public struct OrderPricingLineItem: Sendable, Codable, Equatable, Hashable {
    public let serviceItemId: String
    public let serviceName: String
    public let pricingUnit: PricingUnit
    public let quantity: Int
    public let billedUnits: Int
    public let appliedUnitPriceVnd: Int64
    public let lineTotalVnd: Int64
    public let isAddon: Bool
    public let isTieredPriceApplied: Bool

    public init(
        serviceItemId: String,
        serviceName: String,
        pricingUnit: PricingUnit,
        quantity: Int,
        billedUnits: Int,
        appliedUnitPriceVnd: Int64,
        lineTotalVnd: Int64,
        isAddon: Bool = false,
        isTieredPriceApplied: Bool = false
    ) {
        self.serviceItemId = serviceItemId
        self.serviceName = serviceName
        self.pricingUnit = pricingUnit
        self.quantity = max(0, quantity)
        self.billedUnits = max(0, billedUnits)
        self.appliedUnitPriceVnd = max(0, appliedUnitPriceVnd)
        self.lineTotalVnd = max(0, lineTotalVnd)
        self.isAddon = isAddon
        self.isTieredPriceApplied = isTieredPriceApplied
    }
}

/// Deterministic pricing breakdown computed for a `PrintOrder`.
public struct OrderPricingBreakdown: Sendable, Codable, Equatable, Hashable {
    public let lineItems: [OrderPricingLineItem]
    public let addonItems: [OrderPricingLineItem]
    public let servicesTotalVnd: Int64
    public let addonsTotalVnd: Int64
    public let totalAmountVnd: Int64
    public let paidAmountVnd: Int64
    public let unpaidAmountVnd: Int64
    public let isNonBillableBatch: Bool

    public init(
        lineItems: [OrderPricingLineItem] = [],
        addonItems: [OrderPricingLineItem] = [],
        servicesTotalVnd: Int64 = 0,
        addonsTotalVnd: Int64 = 0,
        totalAmountVnd: Int64 = 0,
        paidAmountVnd: Int64 = 0,
        unpaidAmountVnd: Int64 = 0,
        isNonBillableBatch: Bool = false
    ) {
        self.lineItems = lineItems
        self.addonItems = addonItems
        self.servicesTotalVnd = max(0, servicesTotalVnd)
        self.addonsTotalVnd = max(0, addonsTotalVnd)
        self.totalAmountVnd = max(0, totalAmountVnd)
        self.paidAmountVnd = max(0, paidAmountVnd)
        self.unpaidAmountVnd = max(0, unpaidAmountVnd)
        self.isNonBillableBatch = isNonBillableBatch
    }
}

/// Deterministic, overflow-safe calculator for 2D photo orders, addons, batch runs, and 3D seams.
public enum TieredPricingCalculator {
    public static func calculate(
        order: PrintOrder,
        items: [OrderPhotoItem],
        addons: [OrderAddonItem],
        servicesById: [String: ServiceItem],
        metadata3D: Order3DMetadata? = nil
    ) -> OrderPricingBreakdown {
        if order.isInternalBatchRun || order.layoutMode == .batch {
            return OrderPricingBreakdown(isNonBillableBatch: true)
        }

        let groupedCounts = groupBillablePhotoCounts(
            order: order,
            items: items,
            servicesById: servicesById,
            metadata3D: metadata3D
        )

        var serviceLines: [OrderPricingLineItem] = []
        var servicesTotal: Int64 = 0
        for serviceId in groupedCounts.keys.sorted() {
            guard let count = groupedCounts[serviceId], count > 0,
                  let service = servicesById[serviceId] else {
                continue
            }
            let line = buildServiceLineItem(service: service, count: count, metadata3D: metadata3D)
            serviceLines.append(line)
            servicesTotal = saturatingAdd(servicesTotal, line.lineTotalVnd)
        }

        let (addonLines, addonsTotal) = buildAddonLines(addons: addons, servicesById: servicesById)
        let totalAmount = saturatingAdd(servicesTotal, addonsTotal)
        let paidAmount = min(totalAmount, max(0, order.paidAmountVnd))
        let unpaidAmount = max(0, totalAmount - paidAmount)

        return OrderPricingBreakdown(
            lineItems: serviceLines,
            addonItems: addonLines,
            servicesTotalVnd: servicesTotal,
            addonsTotalVnd: addonsTotal,
            totalAmountVnd: totalAmount,
            paidAmountVnd: paidAmount,
            unpaidAmountVnd: unpaidAmount,
            isNonBillableBatch: false
        )
    }

    private static func groupBillablePhotoCounts(
        order: PrintOrder,
        items: [OrderPhotoItem],
        servicesById: [String: ServiceItem],
        metadata3D: Order3DMetadata?
    ) -> [String: Int] {
        var counts: [String: Int] = [:]
        for item in items where !item.isGiftBonusSlot {
            guard let effectiveServiceId = item.serviceItemId ?? order.primaryServiceId else {
                continue
            }
            let qty = max(0, item.quantity)
            guard qty > 0 else { continue }
            counts[effectiveServiceId] = saturatingAddInt(counts[effectiveServiceId] ?? 0, qty)
        }

        if counts.isEmpty,
           metadata3D != nil,
           let primaryId = order.primaryServiceId,
           let primaryService = servicesById[primaryId],
           primaryService.pricingUnit == .perHeightMm || primaryService.pricingUnit == .perVolumeCm3 {
            counts[primaryId] = 1
        }
        return counts
    }

    private static func buildServiceLineItem(
        service: ServiceItem,
        count: Int,
        metadata3D: Order3DMetadata?
    ) -> OrderPricingLineItem {
        switch service.pricingUnit {
        case .perPhoto:
            let (appliedPrice, isTiered) = resolveUnitPrice(service: service, count: count)
            let lineTotal = saturatingMultiply(Int64(count), appliedPrice)
            return OrderPricingLineItem(
                serviceItemId: service.id,
                serviceName: service.name,
                pricingUnit: service.pricingUnit,
                quantity: count,
                billedUnits: count,
                appliedUnitPriceVnd: appliedPrice,
                lineTotalVnd: lineTotal,
                isAddon: false,
                isTieredPriceApplied: isTiered
            )

        case .perSet:
            let perSet = max(1, service.defaultQuantityPerSet ?? 1)
            let sets = ((count - 1) / perSet) + 1
            let (appliedPrice, isTiered) = resolveUnitPrice(service: service, count: count)
            let lineTotal = saturatingMultiply(Int64(sets), appliedPrice)
            return OrderPricingLineItem(
                serviceItemId: service.id,
                serviceName: service.name,
                pricingUnit: service.pricingUnit,
                quantity: count,
                billedUnits: sets,
                appliedUnitPriceVnd: appliedPrice,
                lineTotalVnd: lineTotal,
                isAddon: false,
                isTieredPriceApplied: isTiered
            )

        case .perHeightMm:
            let lineTotal = computeMetricTotal(
                metric: metadata3D?.targetHeightMm,
                unitPriceVnd: service.unitPriceVnd
            )
            return makeThreeDLineItem(service: service, count: count, lineTotal: lineTotal)

        case .perVolumeCm3:
            let lineTotal = computeMetricTotal(
                metric: metadata3D?.estimatedVolumeCm3,
                unitPriceVnd: service.unitPriceVnd
            )
            return makeThreeDLineItem(service: service, count: count, lineTotal: lineTotal)
        }
    }

    private static func makeThreeDLineItem(
        service: ServiceItem,
        count: Int,
        lineTotal: Int64
    ) -> OrderPricingLineItem {
        OrderPricingLineItem(
            serviceItemId: service.id,
            serviceName: service.name,
            pricingUnit: service.pricingUnit,
            quantity: count,
            billedUnits: 1,
            appliedUnitPriceVnd: max(0, service.unitPriceVnd),
            lineTotalVnd: lineTotal,
            isAddon: false,
            isTieredPriceApplied: false
        )
    }

    private static func buildAddonLines(
        addons: [OrderAddonItem],
        servicesById: [String: ServiceItem]
    ) -> ([OrderPricingLineItem], Int64) {
        let sortedAddons = addons.sorted {
            if $0.serviceItemId != $1.serviceItemId {
                return $0.serviceItemId < $1.serviceItemId
            }
            return $0.id < $1.id
        }

        var lines: [OrderPricingLineItem] = []
        var total: Int64 = 0
        for addon in sortedAddons {
            let quantity = max(0, addon.quantity)
            let unitPrice = max(0, addon.appliedUnitPriceVnd)
            let lineTotal = saturatingMultiply(Int64(quantity), unitPrice)
            let service = servicesById[addon.serviceItemId]
            let line = OrderPricingLineItem(
                serviceItemId: addon.serviceItemId,
                serviceName: service?.name ?? addon.serviceItemId,
                pricingUnit: service?.pricingUnit ?? .perPhoto,
                quantity: quantity,
                billedUnits: quantity,
                appliedUnitPriceVnd: unitPrice,
                lineTotalVnd: lineTotal,
                isAddon: true,
                isTieredPriceApplied: false
            )
            lines.append(line)
            total = saturatingAdd(total, lineTotal)
        }
        return (lines, total)
    }

    private static func resolveUnitPrice(service: ServiceItem, count: Int) -> (Int64, Bool) {
        let meetsThreshold = service.tieredPriceThreshold.map { count >= $0 } ?? false
        if meetsThreshold, let tieredPrice = service.tieredUnitPriceVnd {
            return (max(0, tieredPrice), true)
        }
        return (max(0, service.unitPriceVnd), false)
    }

    private static func computeMetricTotal(metric: Double?, unitPriceVnd: Int64) -> Int64 {
        guard let metric, metric.isFinite, metric > 0 else {
            return 0
        }
        let unitPrice = max(0, unitPriceVnd)
        guard unitPrice > 0 else { return 0 }
        let rounded = (metric * Double(unitPrice)).rounded()
        guard rounded.isFinite, rounded > 0 else { return 0 }
        if rounded >= Double(Int64.max) {
            return Int64.max
        }
        return max(0, Int64(rounded))
    }

    private static func saturatingAdd(_ lhs: Int64, _ rhs: Int64) -> Int64 {
        let (result, overflow) = lhs.addingReportingOverflow(rhs)
        return overflow ? Int64.max : result
    }

    private static func saturatingMultiply(_ lhs: Int64, _ rhs: Int64) -> Int64 {
        let (result, overflow) = lhs.multipliedReportingOverflow(by: rhs)
        return overflow ? Int64.max : result
    }

    private static func saturatingAddInt(_ lhs: Int, _ rhs: Int) -> Int {
        let (result, overflow) = lhs.addingReportingOverflow(rhs)
        return overflow ? Int.max : result
    }
}

/// Formats human-readable Vietnamese receipts for orders and pricing breakdowns.
public enum ReceiptFormatter {
    public static func formatText(
        order: PrintOrder,
        breakdown: OrderPricingBreakdown,
        customer: Customer? = nil
    ) -> String {
        var lines: [String] = [
            "PRINTCRAFT STUDIO - PHIẾU ĐƠN HÀNG",
            "Mã đơn: \(order.orderCode)",
            "Tên đơn: \(order.orderName)"
        ]

        if breakdown.isNonBillableBatch || order.isInternalBatchRun || order.layoutMode == .batch {
            lines.append("Chế độ: Lượt in gom đơn nội bộ (Không tính phí)")
        } else if let customer {
            lines.append("Khách hàng: \(customer.fullName)")
            if !customer.phone.isEmpty {
                lines.append("SĐT: \(customer.phone)")
            }
        } else {
            lines.append("Khách hàng: Khách lẻ")
        }

        if !breakdown.lineItems.isEmpty {
            lines.append("--- Chi tiết dịch vụ ---")
            for item in breakdown.lineItems {
                lines.append(formatLine(item))
            }
        }

        if !breakdown.addonItems.isEmpty {
            lines.append("--- Gia công cộng thêm ---")
            for addon in breakdown.addonItems {
                lines.append(formatLine(addon))
            }
        }

        lines.append("--- Tổng kết ---")
        lines.append("Tổng cộng: \(formatVnd(breakdown.totalAmountVnd))")
        lines.append("Đã thanh toán: \(formatVnd(breakdown.paidAmountVnd))")
        lines.append("Còn nợ: \(formatVnd(breakdown.unpaidAmountVnd))")
        return lines.joined(separator: "\n")
    }

    public static func formatVnd(_ amount: Int64) -> String {
        let isNegative = amount < 0
        let magnitude = amount == Int64.min ? UInt64(Int64.max) + 1 : UInt64(abs(amount))
        let digits = Array(String(magnitude))
        var grouped = ""
        for (index, character) in digits.reversed().enumerated() {
            if index > 0, index.isMultiple(of: 3) {
                grouped.append(".")
            }
            grouped.append(character)
        }
        let formatted = String(grouped.reversed())
        return isNegative ? "-\(formatted) VNĐ" : "\(formatted) VNĐ"
    }

    private static func formatLine(_ item: OrderPricingLineItem) -> String {
        switch item.pricingUnit {
        case .perPhoto:
            return "- \(item.serviceName) x\(item.quantity) (\(formatVnd(item.appliedUnitPriceVnd))): "
                + "\(formatVnd(item.lineTotalVnd))"
        case .perSet:
            return "- \(item.serviceName) x\(item.quantity) ảnh (\(item.billedUnits) bộ x "
                + "\(formatVnd(item.appliedUnitPriceVnd))): \(formatVnd(item.lineTotalVnd))"
        case .perHeightMm, .perVolumeCm3:
            return "- \(item.serviceName): \(formatVnd(item.lineTotalVnd))"
        }
    }
}
