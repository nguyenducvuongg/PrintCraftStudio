import Foundation
import PrintCraftCore
import PrintCraftShop
import SwiftUI

struct CustomerCRMView: View {
    @Bindable var store: StudioAppStore
    @State private var query: String = ""
    @State private var selectedCustomerId: String?
    @State private var detailSummary: CustomerDetailSummary?
    @State private var fullName: String = ""
    @State private var phone: String = ""
    @State private var zalo: String = ""
    @State private var notes: String = ""

    var body: some View {
        HSplitView {
            leftListPane
                .frame(minWidth: 280, idealWidth: 340)
            rightDetailPane
                .frame(minWidth: 380)
        }
        .task {
            await store.refreshCustomers(query: query)
        }
    }

    private var leftListPane: some View {
        VStack(spacing: 0) {
            HStack {
                TextField(store.t("crm.searchPlaceholder"), text: $query)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: query) { _, val in
                        Task { await store.refreshCustomers(query: val) }
                    }
                Button(store.t("crm.addCustomer")) {
                    selectedCustomerId = nil
                    detailSummary = nil
                    fullName = ""
                    phone = ""
                    zalo = ""
                    notes = ""
                }
            }
            .padding(12)

            Divider()

            List(store.customers, selection: $selectedCustomerId) { customer in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(customer.fullName)
                            .font(.subheadline.bold())
                        Spacer()
                        if customer.outstandingDebtVnd > 0 {
                            Text(ReceiptFormatter.formatVnd(customer.outstandingDebtVnd))
                                .font(.caption2.bold())
                                .foregroundStyle(.orange)
                        }
                    }
                    Text("\(customer.phone) \(customer.zaloAccount.map { "• Zalo: \($0)" } ?? "")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(store.t("crm.totalOrders")): \(customer.totalOrdersCount) • "
                        + "\(ReceiptFormatter.formatVnd(customer.totalSpentVnd))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 3)
                .tag(customer.id)
            }
            .onChange(of: selectedCustomerId) { _, newId in
                loadCustomerDetail(id: newId)
            }
        }
    }

    private var rightDetailPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(store.t("crm.title"))
                    .font(.title3.bold())

                formFields

                if let summary = detailSummary {
                    Divider()
                    statsRow(summary.customer)
                    orderHistoryList(summary.orders)
                }
            }
            .padding(20)
        }
    }

    private var formFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                labeledField(store.t("crm.fullName"), text: $fullName)
                labeledField(store.t("crm.phone"), text: $phone)
                labeledField(store.t("crm.zalo"), text: $zalo)
            }
            labeledField(store.t("crm.notes"), text: $notes)

            HStack {
                Spacer()
                Button(store.t("crm.save")) {
                    let customer = Customer(
                        id: selectedCustomerId ?? "cust_\(UUID().uuidString.lowercased())",
                        fullName: fullName,
                        phone: phone,
                        zaloAccount: zalo.isEmpty ? nil : zalo,
                        notes: notes.isEmpty ? nil : notes
                    )
                    Task {
                        await store.saveCustomer(customer)
                        selectedCustomerId = customer.id
                        loadCustomerDetail(id: customer.id)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func statsRow(_ customer: Customer) -> some View {
        HStack(spacing: 16) {
            statBox(store.t("crm.totalOrders"), "\(customer.totalOrdersCount)")
            statBox(store.t("crm.totalSpent"), ReceiptFormatter.formatVnd(customer.totalSpentVnd))
            statBox(store.t("crm.debt"), ReceiptFormatter.formatVnd(customer.outstandingDebtVnd))
        }
    }

    private func orderHistoryList(_ orders: [PrintOrder]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(orders) { order in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(order.orderCode) • \(order.orderName)")
                            .font(.subheadline.bold())
                        Text("\(AppL10n.statusLabel(order.status, store.lang)) • "
                            + "\(ReceiptFormatter.formatVnd(order.totalAmountVnd))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(store.t("crm.cloneLastOrder")) {
                        Task { await store.cloneOrderAndOpen(sourceOrderId: order.id) }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(10)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private func labeledField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, text: text)
                .textFieldStyle(.roundedBorder)
        }
    }

    private func statBox(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    private func loadCustomerDetail(id: String?) {
        guard let id else {
            detailSummary = nil
            return
        }
        Task {
            if let fetched = try? await store.repository.fetchCustomerSummary(id: id) {
                detailSummary = fetched
                fullName = fetched.customer.fullName
                phone = fetched.customer.phone
                zalo = fetched.customer.zaloAccount ?? ""
                notes = fetched.customer.notes ?? ""
            }
        }
    }
}
