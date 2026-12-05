import Foundation

public struct Customer: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public var fullName: String
    public var phone: String
    public var zaloAccount: String?
    public var notes: String?
    public var customerSince: Date
    public var totalOrdersCount: Int
    public var totalSpentVnd: Int64
    public var outstandingDebtVnd: Int64
    public var lastOrderDate: Date?
    public var updatedAt: Date

    public init(
        id: String = "cust_\(UUID().uuidString.lowercased())",
        fullName: String,
        phone: String,
        zaloAccount: String? = nil,
        notes: String? = nil,
        customerSince: Date = Date(),
        totalOrdersCount: Int = 0,
        totalSpentVnd: Int64 = 0,
        outstandingDebtVnd: Int64 = 0,
        lastOrderDate: Date? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id.trimmedBounded(maxLength: 80, fallback: "cust_\(UUID().uuidString.lowercased())")
        self.fullName = fullName.trimmedBounded(maxLength: 120)
        self.phone = phone.normalizedPhone(maxLength: 24)
        self.zaloAccount = zaloAccount.optionalTrimmedBounded(maxLength: 80)
        self.notes = notes.optionalTrimmedBounded(maxLength: 2000)
        self.customerSince = customerSince
        self.totalOrdersCount = max(0, totalOrdersCount)
        self.totalSpentVnd = max(0, totalSpentVnd)
        self.outstandingDebtVnd = max(0, outstandingDebtVnd)
        self.lastOrderDate = lastOrderDate
        self.updatedAt = updatedAt
    }
}
