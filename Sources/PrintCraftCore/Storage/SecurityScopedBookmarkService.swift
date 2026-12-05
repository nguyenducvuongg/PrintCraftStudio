import Foundation

/// Errors produced when creating or resolving macOS security-scoped bookmarks.
public enum BookmarkResolutionError: Error, Sendable, Equatable {
    case creationFailed
    case sourceFileMissing
    case resolutionFailed
}

/// Result of resolving a persisted bookmark token back to a file URL.
public struct ResolvedBookmark: Sendable, Equatable {
    public let url: URL
    public let isStale: Bool
    public let refreshedBookmarkData: Data?
    public let isSecurityScoped: Bool

    public init(
        url: URL,
        isStale: Bool,
        refreshedBookmarkData: Data? = nil,
        isSecurityScoped: Bool = false
    ) {
        self.url = url
        self.isStale = isStale
        self.refreshedBookmarkData = refreshedBookmarkData
        self.isSecurityScoped = isSecurityScoped
    }
}

/// Creates and resolves macOS security-scoped bookmarks with non-sandboxed CLI fallback.
public enum SecurityScopedBookmarkService {
    /// Creates bookmark data for `url`, preferring `.withSecurityScope` and falling back when unsandboxed.
    public static func createBookmark(for url: URL) throws -> Data {
        let targetURL = url.standardizedFileURL
        guard FileManager.default.fileExists(atPath: targetURL.path) else {
            throw BookmarkResolutionError.sourceFileMissing
        }

        if let scopedData = try? targetURL.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        ) {
            return scopedData
        }

        do {
            return try targetURL.bookmarkData(
                options: [],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
        } catch {
            throw BookmarkResolutionError.creationFailed
        }
    }

    /// Resolves bookmark data back to its target file URL, throwing `.sourceFileMissing` if the file is gone.
    public static func resolveBookmark(_ bookmarkData: Data) throws -> ResolvedBookmark {
        var isStale = false
        let resolvedURL: URL
        let isSecurityScoped: Bool

        if let scopedURL = try? URL(
            resolvingBookmarkData: bookmarkData,
            options: .withSecurityScope,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) {
            resolvedURL = scopedURL
            isSecurityScoped = true
        } else {
            isStale = false
            do {
                resolvedURL = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: [],
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                isSecurityScoped = false
            } catch {
                if isMissingTargetError(error, bookmarkData: bookmarkData) {
                    throw BookmarkResolutionError.sourceFileMissing
                }
                throw BookmarkResolutionError.resolutionFailed
            }
        }

        let didStartAccess = isSecurityScoped ? resolvedURL.startAccessingSecurityScopedResource() : false
        defer {
            if didStartAccess {
                resolvedURL.stopAccessingSecurityScopedResource()
            }
        }

        guard FileManager.default.fileExists(atPath: resolvedURL.path) else {
            throw BookmarkResolutionError.sourceFileMissing
        }

        let refreshed = isStale ? (try? createBookmark(for: resolvedURL)) : nil
        return ResolvedBookmark(
            url: resolvedURL,
            isStale: isStale,
            refreshedBookmarkData: refreshed,
            isSecurityScoped: isSecurityScoped
        )
    }

    private static func isMissingTargetError(_ error: Error, bookmarkData: Data) -> Bool {
        if let embeddedPath = URL.resourceValues(forKeys: [.pathKey], fromBookmarkData: bookmarkData)?.path,
           !FileManager.default.fileExists(atPath: embeddedPath) {
            return true
        }
        let nsError = error as NSError
        return nsError.domain == NSCocoaErrorDomain
            && (nsError.code == NSFileNoSuchFileError || nsError.code == NSFileReadNoSuchFileError)
    }
}
