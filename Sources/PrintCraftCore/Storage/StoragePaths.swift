import Foundation

/// Canonical filesystem layout for PrintCraft Studio databases, project workspaces, models, and caches.
public struct StoragePaths: Sendable, Equatable {
    public let rootDirectory: URL
    public let cachesDirectory: URL
    public let externalDataRoot: URL?

    /// Creates a storage layout rooted at `rootDirectory`.
    /// When `cachesDirectory` is omitted, caches live under `rootDirectory/caches` so tests remain isolated.
    public init(
        rootDirectory: URL,
        cachesDirectory: URL? = nil,
        externalDataRoot: URL? = nil
    ) {
        self.rootDirectory = rootDirectory.standardizedFileURL
        self.cachesDirectory = (cachesDirectory ?? rootDirectory.appendingPathComponent("caches", isDirectory: true))
            .standardizedFileURL
        self.externalDataRoot = externalDataRoot?.standardizedFileURL
    }

    /// Standard macOS user-domain storage locations (`~/Library/Application Support/PrintCraftStudio` and `Caches`).
    public static let standard = StoragePaths(
        rootDirectory: defaultApplicationSupportRoot(),
        cachesDirectory: defaultCachesRoot(),
        externalDataRoot: nil
    )

    /// Standard macOS user-domain locations with an optional external root (e.g. external SSD) for `projects/` and `models/`.
    public static func standard(externalDataRoot: URL?) -> StoragePaths {
        StoragePaths(
            rootDirectory: defaultApplicationSupportRoot(),
            cachesDirectory: defaultCachesRoot(),
            externalDataRoot: externalDataRoot
        )
    }

    private var dataRoot: URL {
        externalDataRoot ?? rootDirectory
    }

    public var dbFileURL: URL {
        rootDirectory.appendingPathComponent("db/studio.sqlite", isDirectory: false)
    }

    public var backupsDir: URL {
        rootDirectory.appendingPathComponent("db/backups", isDirectory: true)
    }

    public var profilesDir: URL {
        rootDirectory.appendingPathComponent("profiles", isDirectory: true)
    }

    public var orders2DDir: URL {
        dataRoot.appendingPathComponent("projects/orders_2d", isDirectory: true)
    }

    public var models3DDir: URL {
        dataRoot.appendingPathComponent("projects/models_3d", isDirectory: true)
    }

    public var modelsDir: URL {
        dataRoot.appendingPathComponent("models", isDirectory: true)
    }

    public var thumbnailsCacheDir: URL {
        cachesDirectory.appendingPathComponent("thumbnails", isDirectory: true)
    }

    public var tempRendersDir: URL {
        cachesDirectory.appendingPathComponent("temp_renders", isDirectory: true)
    }

    public var aiTempDir: URL {
        cachesDirectory.appendingPathComponent("ai_temp", isDirectory: true)
    }

    /// Creates all managed directories if they do not yet exist.
    public func ensureDirectoriesExist() throws {
        let directories = [
            dbFileURL.deletingLastPathComponent(),
            backupsDir,
            profilesDir,
            orders2DDir,
            models3DDir,
            modelsDir,
            thumbnailsCacheDir,
            tempRendersDir,
            aiTempDir
        ]
        for directory in directories {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
    }

    private static func defaultApplicationSupportRoot() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
                "Library/Application Support",
                isDirectory: true
            )
        return base.appendingPathComponent("PrintCraftStudio", isDirectory: true)
    }

    private static func defaultCachesRoot() -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
                "Library/Caches",
                isDirectory: true
            )
        return base.appendingPathComponent("PrintCraftStudio", isDirectory: true)
    }
}
