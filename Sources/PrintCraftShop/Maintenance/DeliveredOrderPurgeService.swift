import Foundation
import GRDB
import PrintCraftCore

/// Cleans up disk artifacts for delivered orders past retention while preserving CRM and pricing records.
public final class DeliveredOrderPurgeService: Sendable {
    public let database: AppDatabase
    public let storagePaths: StoragePaths

    public init(database: AppDatabase, storagePaths: StoragePaths) {
        self.database = database
        self.storagePaths = storagePaths
    }

    /// Purges artifacts under `orders_2d/<orderId>` and AI temp caches for delivered orders at or before cutoff.
    @discardableResult
    public func purgeDeliveredOrderArtifacts(olderThanDays: Int) async throws -> PurgeReport {
        let now = Date()
        let cutoffDate: Date = if olderThanDays <= 0 {
            now
        } else {
            Calendar.current.date(byAdding: .day, value: -olderThanDays, to: now)
                ?? now.addingTimeInterval(-Double(olderThanDays) * 86_400)
        }

        let candidates = try await fetchPurgeCandidates(cutoffDate: cutoffDate)
        guard !candidates.isEmpty else {
            return PurgeReport(purgedAt: now)
        }

        // Validate every candidate path BEFORE touching disk so malformed IDs abort cleanly.
        let validatedTargets = try candidates.map { candidate in
            try buildValidatedTarget(for: candidate)
        }

        let removalStats = removeDiskArtifacts(for: validatedTargets)
        let purgedIds = validatedTargets.map(\.order.id)

        try await markOrdersPurgedInDatabase(orderIds: purgedIds, purgedAt: now)

        return PurgeReport(
            purgedOrderIds: purgedIds,
            removedArtifactCount: removalStats.removedCount,
            freedBytes: removalStats.freedBytes,
            purgedAt: now
        )
    }
}

private extension DeliveredOrderPurgeService {
    struct PurgeCandidate: Sendable {
        let order: PrintOrder
        let safeCacheRelPaths: [String]
    }

    struct ValidatedTarget: Sendable {
        let order: PrintOrder
        let orderDirURL: URL
        let cacheFileURLs: [URL]
    }

    func fetchPurgeCandidates(cutoffDate: Date) async throws -> [PurgeCandidate] {
        try await database.dbWriter.read { database in
            let orders = try PrintOrder
                .filter(
                    Column("status") == OrderStatus.delivered.rawValue
                        && Column("purged_at") == nil
                        && Column("updated_at") <= cutoffDate
                )
                .order(Column("updated_at").asc, Column("id").asc)
                .fetchAll(database)

            guard !orders.isEmpty else { return [] }

            let candidateIds = Set(orders.map(\.id))
            let activeCachePaths = try Set(
                String.fetchAll(
                    database,
                    sql: """
                    SELECT DISTINCT opi.enhanced_cache_rel_path
                    FROM order_photo_items opi
                    JOIN print_orders po ON po.id = opi.order_id
                    WHERE opi.enhanced_cache_rel_path IS NOT NULL
                      AND (po.status != 'delivered' OR po.purged_at IS NOT NULL OR po.updated_at > ?)
                    """,
                    arguments: [cutoffDate]
                )
            )

            return try orders.map { order in
                let orderCachePaths = try String.fetchAll(
                    database,
                    sql: """
                    SELECT DISTINCT enhanced_cache_rel_path
                    FROM order_photo_items
                    WHERE order_id = ? AND enhanced_cache_rel_path IS NOT NULL
                    """,
                    arguments: [order.id]
                )
                let removablePaths = orderCachePaths.filter {
                    !activeCachePaths.contains($0) && candidateIds.contains(order.id)
                }
                return PurgeCandidate(order: order, safeCacheRelPaths: removablePaths)
            }
        }
    }

    func buildValidatedTarget(for candidate: PurgeCandidate) throws -> ValidatedTarget {
        let validatedOrderId = try IDValidator.validateOrderID(candidate.order.id)
        let orderDirURL = try IDValidator.safeChildURL(
            parent: storagePaths.orders2DDir,
            childName: validatedOrderId
        )
        let cacheURLs = try candidate.safeCacheRelPaths.map { relPath in
            try safeRelativeDescendant(parent: storagePaths.aiTempDir, relativePath: relPath)
        }
        return ValidatedTarget(order: candidate.order, orderDirURL: orderDirURL, cacheFileURLs: cacheURLs)
    }

    func safeRelativeDescendant(parent: URL, relativePath: String) throws -> URL {
        let components = relativePath.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard !components.isEmpty else {
            throw StorageSecurityError.pathTraversalDetected
        }
        var current = parent.standardizedFileURL
        for component in components {
            current = try IDValidator.safeChildURL(parent: current, childName: component)
        }
        return current
    }

    func removeDiskArtifacts(for targets: [ValidatedTarget]) -> (removedCount: Int, freedBytes: Int64) {
        let fileManager = FileManager.default
        var removedCount = 0
        var freedBytes: Int64 = 0
        var deletedCachePaths: Set<String> = []

        for target in targets {
            if fileManager.fileExists(atPath: target.orderDirURL.path) {
                let stats = measureDirectoryFiles(at: target.orderDirURL, fileManager: fileManager)
                if (try? fileManager.removeItem(at: target.orderDirURL)) != nil {
                    removedCount += stats.fileCount
                    freedBytes += stats.totalBytes
                }
            }

            for cacheURL in target.cacheFileURLs {
                let canonicalPath = cacheURL.standardizedFileURL.path
                guard !deletedCachePaths.contains(canonicalPath),
                      fileManager.fileExists(atPath: canonicalPath) else {
                    continue
                }
                let size = fileByteSize(at: cacheURL)
                if (try? fileManager.removeItem(at: cacheURL)) != nil {
                    deletedCachePaths.insert(canonicalPath)
                    removedCount += 1
                    freedBytes += size
                }
            }
        }

        return (removedCount, freedBytes)
    }

    func measureDirectoryFiles(at directoryURL: URL, fileManager: FileManager) -> (fileCount: Int, totalBytes: Int64) {
        var fileCount = 0
        var totalBytes: Int64 = 0
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey]
        guard let enumerator = fileManager.enumerator(at: directoryURL, includingPropertiesForKeys: keys) else {
            return (0, 0)
        }
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: Set(keys)),
                  values.isRegularFile == true else {
                continue
            }
            fileCount += 1
            totalBytes += Int64(values.fileSize ?? 0)
        }
        return (fileCount, totalBytes)
    }

    func fileByteSize(at fileURL: URL) -> Int64 {
        let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values?.isRegularFile == true else { return 0 }
        return Int64(values?.fileSize ?? 0)
    }

    func markOrdersPurgedInDatabase(orderIds: [String], purgedAt: Date) async throws {
        guard !orderIds.isEmpty else { return }
        try await database.dbWriter.write { database in
            for orderId in orderIds {
                try database.execute(
                    sql: """
                    UPDATE print_orders
                    SET purged_at = ?, exported_pdf_rel_path = NULL
                    WHERE id = ?
                    """,
                    arguments: [purgedAt, orderId]
                )
                try database.execute(
                    sql: """
                    UPDATE order_photo_items
                    SET archived_rel_path = NULL, enhanced_cache_rel_path = NULL
                    WHERE order_id = ?
                    """,
                    arguments: [orderId]
                )
            }
        }
    }
}
