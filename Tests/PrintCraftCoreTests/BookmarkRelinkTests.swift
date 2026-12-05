import Foundation
@testable import PrintCraftCore
import Testing

@Test func createAndResolveBookmarkSucceedsForExistingFile() throws {
    let tmp = FileManager.default.temporaryDirectory
        .appendingPathComponent("PrintCraftBookmarkTests-\(UUID().uuidString)", isDirectory: true)
    let file = tmp.appendingPathComponent("photo.jpg")
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    try Data("jpeg-bytes".utf8).write(to: file)
    let bookmark = try SecurityScopedBookmarkService.createBookmark(for: file)
    let resolved = try SecurityScopedBookmarkService.resolveBookmark(bookmark)

    #expect(resolved.url.standardizedFileURL == file.standardizedFileURL)
    #expect(resolved.isStale == false)
}

@Test func corruptOrMissingSourceReportsRecoverableIssue() throws {
    let tmp = FileManager.default.temporaryDirectory
        .appendingPathComponent("PrintCraftBookmarkMissing-\(UUID().uuidString)", isDirectory: true)
    let file = tmp.appendingPathComponent("missing.jpg")
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    try Data("test".utf8).write(to: file)
    let bookmark = try SecurityScopedBookmarkService.createBookmark(for: file)
    try FileManager.default.removeItem(at: file)

    #expect(throws: BookmarkResolutionError.sourceFileMissing) {
        _ = try SecurityScopedBookmarkService.resolveBookmark(bookmark)
    }
}

@Test func corruptBookmarkDataThrowsResolutionFailed() {
    let corruptData = Data("not-a-valid-macos-bookmark".utf8)
    #expect(throws: BookmarkResolutionError.resolutionFailed) {
        _ = try SecurityScopedBookmarkService.resolveBookmark(corruptData)
    }
}

@Test func createBookmarkForMissingFileThrowsSourceFileMissing() {
    let missingURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("nonexistent-\(UUID().uuidString).jpg")
    #expect(throws: BookmarkResolutionError.sourceFileMissing) {
        _ = try SecurityScopedBookmarkService.createBookmark(for: missingURL)
    }
}
