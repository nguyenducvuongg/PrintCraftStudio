import Foundation
import PrintCraftCore
import PrintCraftShop
import SwiftUI

struct KanbanBoardView: View {
    @Bindable var store: StudioAppStore
    @State private var searchText: String = ""
    @State private var receiptPreviewText: String?

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(OrderStatus.allCases, id: \.self) { status in
                        kanbanColumn(status)
                    }
                }
                .padding(16)
            }
        }
        .sheet(isPresented: Binding(
            get: { receiptPreviewText != nil },
            set: { if !$0 { receiptPreviewText = nil } }
        )) {
            receiptSheet
        }
        .task {
            await store.refreshKanban()
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            Text(store.t("kanban.title"))
                .font(.title3.bold())

            TextField(store.t("kanban.searchPlaceholder"), text: $searchText)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 260)
                .onChange(of: searchText) { _, newValue in
                    store.kanbanFilter.searchText = newValue
                    Task { await store.refreshKanban() }
                }

            Toggle(store.t("kanban.onlyUnpaid"), isOn: Binding(
                get: { store.kanbanFilter.onlyUnpaid },
                set: { newVal in
                    store.kanbanFilter.onlyUnpaid = newVal
                    Task { await store.refreshKanban() }
                }
            ))
            .toggleStyle(.switch)

            Spacer()

            unpaidTotalPill
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var unpaidTotalPill: some View {
        let unpaidSum = OrderStatus.allCases
            .flatMap { store.kanbanOrders[$0] ?? [] }
            .reduce(Int64(0)) { $0 + $1.order.unpaidAmountVnd }
        return HStack(spacing: 6) {
            Text(store.t("kanban.totalUnpaidBanner"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(ReceiptFormatter.formatVnd(unpaidSum))
                .font(.callout.monospacedDigit().bold())
                .foregroundStyle(unpaidSum > 0 ? .orange : .green)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.quaternary, in: Capsule())
    }

    private func kanbanColumn(_ status: OrderStatus) -> some View {
        let items = store.kanbanOrders[status] ?? []
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(AppL10n.statusLabel(status, store.lang))
                    .font(.headline)
                Spacer()
                Text("\(items.count)")
                    .font(.caption.monospacedDigit().bold())
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(.quaternary, in: Capsule())
            }
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(items) { summary in
                        orderCard(summary)
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 280)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func orderCard(_ summary: PrintOrderSummary) -> some View {
        let order = summary.order
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(order.orderCode)
                    .font(.caption.monospaced().bold())
                    .foregroundStyle(.secondary)
                Spacer()
                if summary.blurryItemCount > 0 {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Text(order.orderName)
                .font(.subheadline.bold())

            if let name = summary.customerName {
                Text("\(name) \(summary.customerPhone.map { "• \($0)" } ?? "")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("\(summary.totalPhotoCount) \(store.t("canvas.totalPhotos"))")
                    .font(.caption)
                Spacer()
                Text(ReceiptFormatter.formatVnd(order.totalAmountVnd))
                    .font(.caption.monospacedDigit().bold())
            }

            if order.unpaidAmountVnd > 0 {
                Text("\(store.t("crm.debt")): \(ReceiptFormatter.formatVnd(order.unpaidAmountVnd))")
                    .font(.caption2.bold())
                    .foregroundStyle(.orange)
            }

            cardActions(order)
        }
        .padding(10)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }

    private func cardActions(_ order: PrintOrder) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Button(store.t("kanban.openInStudio")) {
                    Task { await store.openOrder(id: order.id) }
                }
                .controlSize(.small)

                Button(store.t("kanban.cloneOrder")) {
                    Task { await store.cloneOrderAndOpen(sourceOrderId: order.id) }
                }
                .controlSize(.small)
            }

            HStack(spacing: 6) {
                if order.unpaidAmountVnd > 0 {
                    Button(store.t("kanban.recordPayment")) {
                        Task { await store.recordFullPayment(orderId: order.id, totalAmountVnd: order.totalAmountVnd) }
                    }
                    .controlSize(.small)
                    .buttonStyle(.borderedProminent)
                }

                Menu(AppL10n.statusLabel(order.status, store.lang)) {
                    ForEach(OrderStatus.allCases, id: \.self) { nextStatus in
                        Button(AppL10n.statusLabel(nextStatus, store.lang)) {
                            Task { await store.updateOrderStatus(orderId: order.id, to: nextStatus) }
                        }
                    }
                }
                .controlSize(.small)

                Button(store.t("kanban.printReceipt")) {
                    Task { await openReceipt(orderId: order.id) }
                }
                .controlSize(.small)
            }
        }
    }

    private var receiptSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(store.t("kanban.printReceipt"))
                .font(.headline)
            ScrollView {
                Text(receiptPreviewText ?? "")
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Spacer()
                Button(store.t("crop.done")) {
                    receiptPreviewText = nil
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 460, height: 380)
    }

    private func openReceipt(orderId: String) async {
        guard let aggregate = try? await store.repository.fetchOrder(id: orderId) else { return }
        let servicesById = Dictionary(uniqueKeysWithValues: store.services.map { ($0.id, $0) })
        let breakdown = TieredPricingCalculator.calculate(
            order: aggregate.order,
            items: aggregate.items,
            addons: aggregate.addons,
            servicesById: servicesById,
            metadata3D: aggregate.metadata3D
        )
        receiptPreviewText = ReceiptFormatter.formatText(
            order: aggregate.order,
            breakdown: breakdown,
            customer: aggregate.customer
        )
    }
}
