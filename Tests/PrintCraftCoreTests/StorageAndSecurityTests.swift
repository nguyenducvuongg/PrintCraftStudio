import Foundation
@testable import PrintCraftCore
import Testing

@Test func idValidatorBlocksPathTraversal() {
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateOrderID("../etc/passwd") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateOrderID("ord_../../bad") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateOrderID("ord_short") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateOrderID("") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateOrderID("ord_valid123\n") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateProjectID("project_12") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateProjectID("proj_123") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateProjectID("proj_12345") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateProjectID("proj_12ab") }
    #expect((try? IDValidator.validateOrderID("ord_20261205_001")) == "ord_20261205_001")
    #expect((try? IDValidator.validateOrderID("ord_12345678")) == "ord_12345678")
    let max40 = "ord_" + String(repeating: "a", count: 40)
    #expect((try? IDValidator.validateOrderID(max40)) == max40)
    #expect(throws: StorageSecurityError.self) {
        try IDValidator.validateOrderID("ord_" + String(repeating: "a", count: 41))
    }
    #expect((try? IDValidator.validateProjectID("proj_0001")) == "proj_0001")
}

@Test func safeChildURLBlocksTraversalAndPrefixCollision() throws {
    let parentA = URL(fileURLWithPath: "/tmp/a", isDirectory: true)
    let parentAB = URL(fileURLWithPath: "/tmp/ab", isDirectory: true)

    #expect(throws: StorageSecurityError.pathTraversalDetected) {
        try IDValidator.safeChildURL(parent: parentA, childName: "")
    }
    #expect(throws: StorageSecurityError.pathTraversalDetected) {
        try IDValidator.safeChildURL(parent: parentA, childName: ".")
    }
    #expect(throws: StorageSecurityError.pathTraversalDetected) {
        try IDValidator.safeChildURL(parent: parentA, childName: "..")
    }
    #expect(throws: StorageSecurityError.pathTraversalDetected) {
        try IDValidator.safeChildURL(parent: parentA, childName: "../ab/secret.txt")
    }
    #expect(throws: StorageSecurityError.pathTraversalDetected) {
        try IDValidator.safeChildURL(parent: parentA, childName: "sub/file.txt")
    }
    #expect(throws: StorageSecurityError.pathTraversalDetected) {
        try IDValidator.safeChildURL(parent: parentA, childName: "sub\\file.txt")
    }

    let validChild = try IDValidator.safeChildURL(parent: parentA, childName: "ord_20261205_001")
    #expect(validChild.path == "/tmp/a/ord_20261205_001")
    #expect(validChild.path.hasPrefix(parentAB.path + "/") == false)
}

@Test func storagePathsIsolatesCachesAndSupportsExternalDataRoot() throws {
    let base = FileManager.default.temporaryDirectory
        .appendingPathComponent("PrintCraftStorageTests-\(UUID().uuidString)", isDirectory: true)
    let root = base.appendingPathComponent("app_support", isDirectory: true)
    let external = base.appendingPathComponent("external_ssd", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: base) }

    let isolated = StoragePaths(rootDirectory: root)
    #expect(isolated.cachesDirectory == root.appendingPathComponent("caches", isDirectory: true).standardizedFileURL)
    #expect(isolated.thumbnailsCacheDir.path.hasPrefix(root.path))
    #expect(isolated.tempRendersDir.path.hasPrefix(root.path))
    #expect(isolated.aiTempDir.path.hasPrefix(root.path))
    #expect(isolated.dbFileURL == root.appendingPathComponent("db/studio.sqlite").standardizedFileURL)
    #expect(isolated.backupsDir == root.appendingPathComponent("db/backups", isDirectory: true).standardizedFileURL)
    #expect(isolated.profilesDir == root.appendingPathComponent("profiles", isDirectory: true).standardizedFileURL)
    #expect(
        isolated.orders2DDir == root.appendingPathComponent("projects/orders_2d", isDirectory: true).standardizedFileURL
    )
    #expect(
        isolated.models3DDir == root.appendingPathComponent("projects/models_3d", isDirectory: true).standardizedFileURL
    )
    #expect(isolated.modelsDir == root.appendingPathComponent("models", isDirectory: true).standardizedFileURL)

    let withExternal = StoragePaths(rootDirectory: root, externalDataRoot: external)
    #expect(withExternal.dbFileURL == isolated.dbFileURL)
    #expect(withExternal.backupsDir == isolated.backupsDir)
    #expect(withExternal.profilesDir == isolated.profilesDir)
    #expect(withExternal.thumbnailsCacheDir == isolated.thumbnailsCacheDir)
    #expect(
        withExternal.orders2DDir == external
            .appendingPathComponent("projects/orders_2d", isDirectory: true)
            .standardizedFileURL
    )
    #expect(
        withExternal.models3DDir == external
            .appendingPathComponent("projects/models_3d", isDirectory: true)
            .standardizedFileURL
    )
    #expect(withExternal.modelsDir == external.appendingPathComponent("models", isDirectory: true).standardizedFileURL)

    try withExternal.ensureDirectoriesExist()
    let requiredDirs = [
        withExternal.dbFileURL.deletingLastPathComponent(),
        withExternal.backupsDir,
        withExternal.profilesDir,
        withExternal.orders2DDir,
        withExternal.models3DDir,
        withExternal.modelsDir,
        withExternal.thumbnailsCacheDir,
        withExternal.tempRendersDir,
        withExternal.aiTempDir
    ]
    for dir in requiredDirs {
        var isDir = ObjCBool(false)
        #expect(FileManager.default.fileExists(atPath: dir.path, isDirectory: &isDir))
        #expect(isDir.boolValue)
    }

    let standard = StoragePaths.standard
    #expect(standard.rootDirectory.path.contains("Application Support/PrintCraftStudio"))
    #expect(standard.cachesDirectory.path.contains("Caches/PrintCraftStudio"))
}

@Test func apfsCoWHelperClonesFileAndDirectoryPreservingIsolation() throws {
    let tmp = FileManager.default.temporaryDirectory
        .appendingPathComponent("PrintCraftCoWTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let srcFile = tmp.appendingPathComponent("original.txt")
    let dstFile = tmp.appendingPathComponent("cloned.txt")
    let originalData = Data("PrintCraft CoW payload".utf8)
    try originalData.write(to: srcFile)

    try APFSCoWHelper.cloneItem(at: srcFile, to: dstFile)
    #expect(try Data(contentsOf: dstFile) == originalData)

    try Data("Modified clone".utf8).write(to: dstFile)
    #expect(try Data(contentsOf: srcFile) == originalData)

    let srcDir = tmp.appendingPathComponent("src_dir", isDirectory: true)
    let nested = srcDir.appendingPathComponent("nested.bin")
    try FileManager.default.createDirectory(at: srcDir, withIntermediateDirectories: true)
    try Data([1, 2, 3, 4]).write(to: nested)

    let dstDir = tmp.appendingPathComponent("dst_dir", isDirectory: true)
    try APFSCoWHelper.cloneItem(at: srcDir, to: dstDir)
    #expect(try Data(contentsOf: dstDir.appendingPathComponent("nested.bin")) == Data([1, 2, 3, 4]))

    #expect(throws: Error.self) {
        try APFSCoWHelper.cloneItem(
            at: tmp.appendingPathComponent("does_not_exist"),
            to: tmp.appendingPathComponent("x")
        )
    }
}
