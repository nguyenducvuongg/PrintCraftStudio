import Foundation
import GRDB
import os

/// Performs atomic, non-blocking SQLite snapshots with chronological filename rotation.
public final class SQLiteBackupService: Sendable {
    public let database: AppDatabase
    public let backupsDir: URL

    private static let sequenceLock = OSAllocatedUnfairLock(initialState: UInt64(0))

    public init(database: AppDatabase, backupsDir: URL) {
        self.database = database
        self.backupsDir = backupsDir.standardizedFileURL
    }

    /// Creates an atomic SQLite snapshot using GRDB's `backup(to:)` and prunes old snapshots beyond `keepLastCount`.
    @discardableResult
    public func performSafeBackup(keepLastCount: Int = 14) async throws -> URL {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: backupsDir, withIntermediateDirectories: true)

        let backupName = Self.makeBackupFilename()
        let finalURL = backupsDir.appendingPathComponent(backupName, isDirectory: false)
        let stagingDir = fileManager.temporaryDirectory
            .appendingPathComponent("printcraft-backup-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: stagingDir, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: stagingDir) }

        let stagedURL = stagingDir.appendingPathComponent(backupName, isDirectory: false)
        let destinationQueue = try DatabaseQueue(path: stagedURL.path)
        do {
            try database.dbWriter.backup(to: destinationQueue)
            try destinationQueue.close()
        } catch {
            try? destinationQueue.close()
            throw ShopRepositoryError.backupFailed(error.localizedDescription)
        }

        if fileManager.fileExists(atPath: finalURL.path) {
            try fileManager.removeItem(at: finalURL)
        }
        try fileManager.moveItem(at: stagedURL, to: finalURL)

        let retainLimit = max(1, keepLastCount)
        try pruneOldBackups(retaining: retainLimit, fileManager: fileManager)
        return finalURL
    }

    private func pruneOldBackups(retaining retainLimit: Int, fileManager: FileManager) throws {
        let entries = try fileManager.contentsOfDirectory(
            at: backupsDir,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        let snapshots = entries
            .filter { $0.pathExtension.lowercased() == "sqlite" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }

        guard snapshots.count > retainLimit else { return }
        let excessCount = snapshots.count - retainLimit
        for oldSnapshot in snapshots.prefix(excessCount) {
            try? fileManager.removeItem(at: oldSnapshot)
        }
    }

    private static func makeBackupFilename() -> String {
        let sequence = sequenceLock.withLock { current -> UInt64 in
            current &+= 1
            return current
        }
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd-HHmmss-SSS"
        let timestamp = formatter.string(from: Date())
        let suffix = String(UUID().uuidString.prefix(4)).uppercased()
        let seqString = String(format: "%06llu", sequence)
        return "studio-\(timestamp)-\(seqString)-\(suffix).sqlite"
    }
}
