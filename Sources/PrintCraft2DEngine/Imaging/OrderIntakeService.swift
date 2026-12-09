import CoreGraphics
import Foundation
import ImageIO
import PrintCraftCore
import UniformTypeIdentifiers

/// Per-file failure reason recorded in `IntakeBatchResult.skippedFiles` without aborting the batch.
public enum IntakeSkipError: Error, Sendable, Equatable, LocalizedError {
    case fileNotFound(URL)
    case unsupportedFileType(URL)
    case unreadableOrCorruptImage(URL)
    case unreadableOrCorruptPDF(URL)
    case passwordProtectedPDF(URL)
    case thumbnailGenerationFailed(URL)
    case bookmarkCreationFailed(URL)
    case archiveCopyFailed(URL, reason: String)

    public var errorDescription: String? {
        switch self {
        case .fileNotFound(let url):
            return "File not found: '\(url.path)'."
        case .unsupportedFileType(let url):
            return "Unsupported file type: '\(url.lastPathComponent)'."
        case .unreadableOrCorruptImage(let url):
            return "Corrupt or unreadable image: '\(url.lastPathComponent)'."
        case .unreadableOrCorruptPDF(let url):
            return "Corrupt or unreadable PDF: '\(url.lastPathComponent)'."
        case .passwordProtectedPDF(let url):
            return "Password-protected PDF rejected: '\(url.lastPathComponent)'."
        case .thumbnailGenerationFailed(let url):
            return "Could not create thumbnail for '\(url.lastPathComponent)'."
        case .bookmarkCreationFailed(let url):
            return "Could not create security-scoped bookmark for '\(url.lastPathComponent)'."
        case .archiveCopyFailed(let url, let reason):
            return "Failed to archive '\(url.lastPathComponent)': \(reason)."
        }
    }
}

/// Record of an individual file skipped during intake.
public struct SkippedIntakeFile: Sendable, Equatable {
    public let url: URL
    public let path: String
    public let error: IntakeSkipError

    public init(url: URL, error: IntakeSkipError) {
        self.url = url.standardizedFileURL
        self.path = url.standardizedFileURL.path
        self.error = error
    }
}

/// Result returned by `OrderIntakeService.ingest`.
public struct IntakeBatchResult: Sendable, Equatable {
    public let acceptedItems: [OrderPhotoItem]
    public let skippedFiles: [SkippedIntakeFile]
    public let thumbnailURLsByItemId: [String: URL]

    public init(
        acceptedItems: [OrderPhotoItem],
        skippedFiles: [SkippedIntakeFile],
        thumbnailURLsByItemId: [String: URL]
    ) {
        self.acceptedItems = acceptedItems
        self.skippedFiles = skippedFiles
        self.thumbnailURLsByItemId = thumbnailURLsByItemId
    }
}

/// Ingests mixed files, folders, and multi-page PDFs with corrupt-file isolation, bookmarks, and ~20 KB thumbnails.
public struct OrderIntakeService: Sendable {
    private static let thumbnailMaxPixelSize: Int = 320
    private static let heicCompressionQuality: Double = 0.55
    private static let jpegFallbackQuality: Double = 0.65
    private static let compactThumbnailByteCeiling: Int = 32_768
    private static let pdfReferenceDpi: Double = 300.0
    private static let supportedImageExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "tif", "tiff",
        "bmp", "gif", "webp", "dng", "raw", "cr2", "cr3", "nef", "arw", "raf", "orf"
    ]

    public let storagePaths: StoragePaths
    public let pdfExtractor: PdfPageExtractor

    public init(
        storagePaths: StoragePaths = .standard,
        pdfExtractor: PdfPageExtractor = PdfPageExtractor()
    ) {
        self.storagePaths = storagePaths
        self.pdfExtractor = pdfExtractor
    }

    /// Ingests images, recursive directories, and multi-page PDFs into `OrderPhotoItem` entries.
    public func ingest(
        urls: [URL],
        orderId: String,
        storageMode: StorageMode = .bookmarkReference,
        defaultPhotoSizeMm: SizeMm? = nil,
        startingSlotOrder: Int = 0
    ) throws -> IntakeBatchResult {
        try FileManager.default.createDirectory(
            at: storagePaths.thumbnailsCacheDir,
            withIntermediateDirectories: true
        )
        let originalsDir = try prepareOriginalsDirIfNeeded(orderId: orderId, storageMode: storageMode)
        var state = IntakeBatchState(nextSlotOrder: max(0, startingSlotOrder))
        let context = IntakeContext(
            orderId: orderId,
            storageMode: storageMode,
            originalsDir: originalsDir,
            defaultPhotoSizeMm: defaultPhotoSizeMm
        )

        for fileURL in expandURLs(urls) {
            autoreleasepool {
                processDiscoveredFile(fileURL, context: context, state: &state)
            }
        }
        return IntakeBatchResult(
            acceptedItems: state.accepted,
            skippedFiles: state.skipped,
            thumbnailURLsByItemId: state.thumbs
        )
    }
}

private extension OrderIntakeService {
    enum MediaKind {
        case image
        case pdf
        case unsupported
    }

    struct IntakeContext {
        let orderId: String
        let storageMode: StorageMode
        let originalsDir: URL?
        let defaultPhotoSizeMm: SizeMm?
    }

    struct IntakeBatchState {
        var nextSlotOrder: Int
        var accepted: [OrderPhotoItem] = []
        var skipped: [SkippedIntakeFile] = []
        var thumbs: [String: URL] = [:]
    }

    func processDiscoveredFile(
        _ fileURL: URL,
        context: IntakeContext,
        state: inout IntakeBatchState
    ) {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .fileNotFound(fileURL)))
            return
        }
        switch classifyMedia(at: fileURL) {
        case .pdf:
            ingestPdfFile(fileURL, context: context, state: &state)
        case .image:
            ingestImageFile(fileURL, context: context, state: &state)
        case .unsupported:
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .unsupportedFileType(fileURL)))
        }
    }

    func prepareOriginalsDirIfNeeded(orderId: String, storageMode: StorageMode) throws -> URL? {
        guard storageMode == .archivedCopy else { return nil }
        let orderDir = try IDValidator.safeChildURL(parent: storagePaths.orders2DDir, childName: orderId)
        let originalsDir = try IDValidator.safeChildURL(parent: orderDir, childName: "originals")
        try FileManager.default.createDirectory(at: originalsDir, withIntermediateDirectories: true)
        return originalsDir
    }

    func expandURLs(_ urls: [URL]) -> [URL] {
        var collected: [URL] = []
        let fileManager = FileManager.default
        for rawURL in urls {
            let url = rawURL.standardizedFileURL
            var isDirectory: ObjCBool = false
            if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
                collected.append(contentsOf: enumerateRegularFiles(in: url))
            } else {
                collected.append(url)
            }
        }
        return collected
    }

    func enumerateRegularFiles(in directory: URL) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return []
        }
        var results: [URL] = []
        for case let candidate as URL in enumerator {
            let values = try? candidate.resourceValues(forKeys: [.isRegularFileKey])
            if values?.isRegularFile == true {
                results.append(candidate.standardizedFileURL)
            }
        }
        return results.sorted { $0.path < $1.path }
    }

    func classifyMedia(at url: URL) -> MediaKind {
        let ext = url.pathExtension.lowercased()
        if ext == "pdf" { return .pdf }
        if Self.supportedImageExtensions.contains(ext) { return .image }
        if let type = UTType(filenameExtension: ext) {
            if type.conforms(to: .pdf) { return .pdf }
            if type.conforms(to: .image) { return .image }
        }
        if let resourceType = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType {
            if resourceType.conforms(to: .pdf) { return .pdf }
            if resourceType.conforms(to: .image) { return .image }
        }
        return .unsupported
    }

    func ingestImageFile(_ fileURL: URL, context: IntakeContext, state: inout IntakeBatchState) {
        guard let (pixelW, pixelH, thumbImage) = inspectImageAndThumbnail(at: fileURL) else {
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .unreadableOrCorruptImage(fileURL)))
            return
        }
        let itemId = "item_\(UUID().uuidString.lowercased())"
        guard let (bookmark, archivedRelPath) = prepareBookmarkAndArchive(
            fileURL: fileURL,
            archiveId: itemId,
            context: context,
            skipped: &state.skipped
        ) else {
            return
        }
        guard let thumbURL = writeCompactThumbnail(thumbImage, itemId: itemId) else {
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .thumbnailGenerationFailed(fileURL)))
            return
        }

        let item = OrderPhotoItem(
            id: itemId,
            orderId: context.orderId,
            sourcePathDisplay: fileURL.lastPathComponent,
            bookmarkData: bookmark,
            archivedRelPath: archivedRelPath,
            sourceKind: .image,
            pixelWidth: pixelW,
            pixelHeight: pixelH,
            photoWidthMm: context.defaultPhotoSizeMm?.width ?? 100.0,
            photoHeightMm: context.defaultPhotoSizeMm?.height ?? 150.0,
            slotOrder: state.nextSlotOrder
        )
        state.nextSlotOrder += 1
        state.accepted.append(item)
        state.thumbs[item.id] = thumbURL
    }

    func ingestPdfFile(_ fileURL: URL, context: IntakeContext, state: inout IntakeBatchState) {
        var prepared: (bookmark: Data, archivedRelPath: String?)?
        do {
            try pdfExtractor.extractPages(
                pdfURL: fileURL,
                thumbnailMaxPixelDimension: Self.thumbnailMaxPixelSize,
                onBeforePages: {
                    let archiveGroupId = "pdf_\(UUID().uuidString.lowercased())"
                    prepared = prepareBookmarkAndArchive(
                        fileURL: fileURL,
                        archiveId: archiveGroupId,
                        context: context,
                        skipped: &state.skipped
                    )
                    return prepared != nil
                },
                onPage: { descriptor, pageThumb in
                    guard let prepared else { return }
                    appendPdfPageItem(
                        descriptor: descriptor,
                        pageThumbnail: pageThumb,
                        fileURL: fileURL,
                        bookmark: prepared.bookmark,
                        archivedRelPath: prepared.archivedRelPath,
                        context: context,
                        state: &state
                    )
                }
            )
        } catch PdfExtractionError.passwordProtected {
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .passwordProtectedPDF(fileURL)))
        } catch {
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .unreadableOrCorruptPDF(fileURL)))
        }
    }

    func prepareBookmarkAndArchive(
        fileURL: URL,
        archiveId: String,
        context: IntakeContext,
        skipped: inout [SkippedIntakeFile]
    ) -> (bookmark: Data, archivedRelPath: String?)? {
        guard let bookmark = try? SecurityScopedBookmarkService.createBookmark(for: fileURL) else {
            skipped.append(SkippedIntakeFile(url: fileURL, error: .bookmarkCreationFailed(fileURL)))
            return nil
        }
        guard context.storageMode == .archivedCopy, let originalsDir = context.originalsDir else {
            return (bookmark, nil)
        }
        do {
            let safeFileName = "\(archiveId)_\(fileURL.lastPathComponent)"
            let destination = try IDValidator.safeChildURL(parent: originalsDir, childName: safeFileName)
            try APFSCoWHelper.cloneItem(at: fileURL, to: destination)
            return (bookmark, "\(context.orderId)/originals/\(safeFileName)")
        } catch {
            skipped.append(SkippedIntakeFile(
                url: fileURL,
                error: .archiveCopyFailed(fileURL, reason: error.localizedDescription)
            ))
            return nil
        }
    }

    func appendPdfPageItem(
        descriptor: PdfPageDescriptor,
        pageThumbnail: CGImage?,
        fileURL: URL,
        bookmark: Data,
        archivedRelPath: String?,
        context: IntakeContext,
        state: inout IntakeBatchState
    ) {
        guard let pageThumb = pageThumbnail else {
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .unreadableOrCorruptPDF(fileURL)))
            return
        }

        let itemId = "item_\(UUID().uuidString.lowercased())"
        guard let thumbURL = writeCompactThumbnail(pageThumb, itemId: itemId) else {
            state.skipped.append(SkippedIntakeFile(url: fileURL, error: .thumbnailGenerationFailed(fileURL)))
            return
        }

        let ptsToPixels = Self.pdfReferenceDpi / 72.0
        let pixelW = max(1, Int((Double(descriptor.physicalSizePt.width) * ptsToPixels).rounded()))
        let pixelH = max(1, Int((Double(descriptor.physicalSizePt.height) * ptsToPixels).rounded()))
        let defaultMm = context.defaultPhotoSizeMm
        let widthMm = defaultMm?.width ?? min(1500.0, max(5.0, descriptor.physicalSizeMm.width))
        let heightMm = defaultMm?.height ?? min(1500.0, max(5.0, descriptor.physicalSizeMm.height))

        let item = OrderPhotoItem(
            id: itemId,
            orderId: context.orderId,
            sourcePathDisplay: "\(fileURL.lastPathComponent)#p\(descriptor.pageIndex + 1)",
            bookmarkData: bookmark,
            archivedRelPath: archivedRelPath,
            sourceKind: .pdfPage,
            pdfPageIndex: descriptor.pageIndex,
            pixelWidth: pixelW,
            pixelHeight: pixelH,
            photoWidthMm: widthMm,
            photoHeightMm: heightMm,
            slotOrder: state.nextSlotOrder
        )
        state.nextSlotOrder += 1
        state.accepted.append(item)
        state.thumbs[item.id] = thumbURL
    }

    func inspectImageAndThumbnail(at url: URL) -> (width: Int, height: Int, thumbnail: CGImage)? {
        let sourceOpts = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOpts),
              CGImageSourceGetCount(source) > 0,
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, sourceOpts) as? [CFString: Any],
              let rawWidth = props[kCGImagePropertyPixelWidth] as? Int,
              let rawHeight = props[kCGImagePropertyPixelHeight] as? Int,
              rawWidth > 0, rawHeight > 0 else {
            return nil
        }

        let orientation = (props[kCGImagePropertyOrientation] as? Int) ?? 1
        let swapsAxes = (5...8).contains(orientation)
        let visualWidth = swapsAxes ? rawHeight : rawWidth
        let visualHeight = swapsAxes ? rawWidth : rawHeight

        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: false,
            kCGImageSourceThumbnailMaxPixelSize: Self.thumbnailMaxPixelSize
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOpts as CFDictionary) else {
            return nil
        }
        return (visualWidth, visualHeight, thumbnail)
    }

    func writeCompactThumbnail(_ image: CGImage, itemId: String) -> URL? {
        let heicURL = storagePaths.thumbnailsCacheDir.appendingPathComponent("\(itemId).heic")
        if encodeThumbnail(image, to: heicURL, type: UTType.heic.identifier, quality: Self.heicCompressionQuality) {
            shrinkIfNeeded(image: image, url: heicURL, type: UTType.heic.identifier)
            return heicURL
        }
        try? FileManager.default.removeItem(at: heicURL)

        let jpgURL = storagePaths.thumbnailsCacheDir.appendingPathComponent("\(itemId).jpg")
        if encodeThumbnail(image, to: jpgURL, type: UTType.jpeg.identifier, quality: Self.jpegFallbackQuality) {
            shrinkIfNeeded(image: image, url: jpgURL, type: UTType.jpeg.identifier)
            return jpgURL
        }
        try? FileManager.default.removeItem(at: jpgURL)
        return nil
    }

    func encodeThumbnail(_ image: CGImage, to url: URL, type: String, quality: Double) -> Bool {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, type as CFString, 1, nil) else {
            return false
        }
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            return false
        }
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        return size > 0
    }

    func shrinkIfNeeded(image: CGImage, url: URL, type: String) {
        let currentSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        if currentSize > Self.compactThumbnailByteCeiling {
            _ = encodeThumbnail(image, to: url, type: type, quality: 0.4)
        }
    }
}
